import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The MVVM import rules in CLAUDE.md, checked on the source files.
void main() {
  final imports = _importsByFile();

  test('every file in lib/ belongs to one layer', () {
    final layers = [
      RegExp(r'^lib/(main|app)\.dart$'),
      RegExp(r'^lib/config/'),
      RegExp(r'^lib/domain/models/'),
      RegExp(r'^lib/data/'),
      RegExp(r'^lib/ui/core/'),
      RegExp(r'^lib/ui/\w+/(view_models|views)/'),
    ];
    final strays = imports.keys.where(
      (file) => !layers.any((layer) => layer.hasMatch(file)),
    );
    expect(strays, isEmpty);
  });

  test('the domain models import nothing else from the app or Flutter', () {
    expect(
      _violations(imports, 'lib/domain/', (target) {
        if (target.startsWith('package:flutter/')) return true;
        return target.startsWith('lib/') && !target.startsWith('lib/domain/');
      }),
      isEmpty,
    );
  });

  test('the data layer does not know about the UI', () {
    expect(
      _violations(
        imports,
        'lib/data/',
        (target) =>
            target.startsWith('lib/') &&
            !target.startsWith('lib/domain/') &&
            !target.startsWith('lib/data/'),
      ),
      isEmpty,
    );
  });

  test('view models import no widgets and no views', () {
    expect(
      _violations(imports, RegExp(r'^lib/ui/\w+/view_models/'), (target) {
        if (target.startsWith('package:flutter/')) {
          return target != 'package:flutter/foundation.dart';
        }
        return target.contains('/views/') || target.startsWith('lib/ui/core/');
      }),
      isEmpty,
    );
  });

  test('views never reach the data layer or the config', () {
    expect(
      _violations(
        imports,
        RegExp(r'^lib/ui/\w+/views/'),
        (target) =>
            target.startsWith('lib/data/') || target.startsWith('lib/config/'),
      ),
      isEmpty,
    );
  });
}

/// Every Dart file under `lib/` (as `lib/...`) mapped to what it imports:
/// app files as `lib/...` paths, anything else as written (`dart:...`,
/// `package:flutter/...`).
Map<String, List<String>> _importsByFile() {
  final directive = RegExp(r"^(?:import|export)\s+'([^']+)'", multiLine: true);
  const self = 'package:employee_management/';
  final result = <String, List<String>>{};
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));
  for (final file in files) {
    final path = file.path.replaceAll(r'\', '/');
    final base = Uri.parse(path);
    result[path] = [
      for (final match in directive.allMatches(file.readAsStringSync()))
        switch (match[1]!) {
          final target when target.startsWith(self) =>
            'lib/${target.substring(self.length)}',
          final target when target.contains(':') => target,
          final target => base.resolve(target).path,
        },
    ];
  }
  return result;
}

/// `file → bad import` pairs for files matching [scope] whose imports fail
/// [isForbidden].
List<String> _violations(
  Map<String, List<String>> imports,
  Pattern scope,
  bool Function(String target) isForbidden,
) => [
  for (final MapEntry(key: file, value: targets) in imports.entries)
    if (file.startsWith(scope))
      for (final target in targets)
        if (isForbidden(target)) '$file → $target',
];
