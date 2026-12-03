import 'package:employee_management/domain/models/employee.dart';
import 'package:employee_management/ui/core/themes/app_colors.dart';
import 'package:employee_management/ui/core/themes/app_theme.dart';
import 'package:employee_management/ui/employees/views/widgets/employee_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/test_data.dart';

Future<void> _pumpTile(
  WidgetTester tester,
  Employee employee, {
  double width = 800,
}) async {
  tester.view.physicalSize = Size(width, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: ListView(children: [EmployeeTile(employee: employee)]),
      ),
    ),
  );
}

Card _card(WidgetTester tester, Employee employee) =>
    tester.widget<Card>(find.byKey(ValueKey('employee-tile-${employee.id}')));

Finder _badge(Employee employee) =>
    find.byKey(ValueKey('long-service-badge-${employee.id}'));

void main() {
  group('highlight', () {
    testWidgets('isLongServingActive: true → green card and badge', (
      tester,
    ) async {
      final employee = testEmployee(id: 9, isLongServingActive: true);
      await _pumpTile(tester, employee);

      expect(_card(tester, employee).color, AppColors.highlightBackground);
      expect(_badge(employee), findsOneWidget);
      expect(find.text('Long service'), findsOneWidget);
    });

    testWidgets('isLongServingActive: false → not highlighted, no badge', (
      tester,
    ) async {
      final employee = testEmployee(id: 4, yearsOfService: 2);
      await _pumpTile(tester, employee);

      expect(
        _card(tester, employee).color,
        isNot(AppColors.highlightBackground),
      );
      expect(_badge(employee), findsNothing);
      expect(find.text('Long service'), findsNothing);
    });

    testWidgets('inactive with 10 years and the flag false is not highlighted '
        '(the UI does not recompute the rule)', (tester) async {
      final employee = testEmployee(
        id: 1,
        status: EmployeeStatus.inactive,
        yearsOfService: 10,
        dateOfJoining: DateTime(2016, 1, 18),
        isLongServingActive: false,
      );
      await _pumpTile(tester, employee);

      expect(
        _card(tester, employee).color,
        isNot(AppColors.highlightBackground),
      );
      expect(_badge(employee), findsNothing);
    });

    testWidgets(
      'active with 7 years and the flag false is not highlighted either',
      (tester) async {
        final employee = testEmployee(
          id: 2,
          yearsOfService: 7,
          dateOfJoining: DateTime(2019, 8, 5),
          isLongServingActive: false,
        );
        await _pumpTile(tester, employee);

        expect(
          _card(tester, employee).color,
          isNot(AppColors.highlightBackground),
        );
        expect(_badge(employee), findsNothing);
      },
    );

    testWidgets('the flag alone drives the highlight, even with 0 years', (
      tester,
    ) async {
      final employee = testEmployee(
        id: 7,
        yearsOfService: 0,
        dateOfJoining: DateTime(2026, 12, 2),
        isLongServingActive: true,
      );
      await _pumpTile(tester, employee);

      expect(_card(tester, employee).color, AppColors.highlightBackground);
      expect(_badge(employee), findsOneWidget);
    });
  });

  group('row content', () {
    for (final (years, label) in [(0, '< 1 yr'), (1, '1 yr'), (7, '7 yrs')]) {
      testWidgets('years label: $years → "$label"', (tester) async {
        final employee = testEmployee(id: 3, yearsOfService: years);
        await _pumpTile(tester, employee);

        expect(
          find.text('EMP-0003 · Joined 18 Jan 2016 · $label'),
          findsOneWidget,
        );
      });
    }

    test('yearsOfServiceLabel', () {
      expect(yearsOfServiceLabel(0), '< 1 yr');
      expect(yearsOfServiceLabel(1), '1 yr');
      expect(yearsOfServiceLabel(2), '2 yrs');
      expect(yearsOfServiceLabel(14), '14 yrs');
    });

    testWidgets('shows initials, name, job, code line and status', (
      tester,
    ) async {
      final employee = testEmployee(
        id: 9,
        firstName: 'Vikram',
        lastName: 'Singh',
        designation: 'Principal Engineer',
        department: 'Engineering',
        dateOfJoining: DateTime(2012, 5, 20),
        yearsOfService: 14,
        isLongServingActive: true,
      );
      await _pumpTile(tester, employee);

      expect(find.text('VS'), findsOneWidget);
      expect(find.text('Vikram Singh'), findsOneWidget);
      expect(find.text('Principal Engineer · Engineering'), findsOneWidget);
      expect(
        find.text('EMP-0009 · Joined 20 May 2012 · 14 yrs'),
        findsOneWidget,
      );
      expect(find.text('Active'), findsOneWidget);
    });

    testWidgets('inactive employees get the Inactive chip', (tester) async {
      final employee = testEmployee(status: EmployeeStatus.inactive);
      await _pumpTile(tester, employee);

      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('Active'), findsNothing);
    });
  });

  group('accessibility', () {
    testWidgets('a highlighted row announces "long-serving active employee"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final employee = testEmployee(id: 9, isLongServingActive: true);
      await _pumpTile(tester, employee);

      expect(
        find.bySemanticsLabel(RegExp('long-serving active employee')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('a normal row does not', (tester) async {
      final handle = tester.ensureSemantics();
      final employee = testEmployee(id: 4);
      await _pumpTile(tester, employee);

      expect(
        find.bySemanticsLabel(RegExp('long-serving active employee')),
        findsNothing,
      );
      expect(find.bySemanticsLabel(RegExp('Arjun Mehta')), findsOneWidget);
      handle.dispose();
    });

    test('badge text on the accent keeps at least 4.5:1 contrast', () {
      expect(
        _contrast(AppColors.onHighlightAccent, AppColors.highlightAccent),
        greaterThanOrEqualTo(4.5),
      );
    });

    testWidgets('row text on the highlight background keeps 4.5:1 contrast', (
      tester,
    ) async {
      await _pumpTile(tester, testEmployee(isLongServingActive: true));
      final colors = Theme.of(tester.element(find.byType(EmployeeTile)))
          .colorScheme;

      for (final text in [
        colors.onSurface,
        colors.onSurfaceVariant,
        colors.primary,
      ]) {
        expect(
          _contrast(text, AppColors.highlightBackground),
          greaterThanOrEqualTo(4.5),
        );
      }
    });
  });

  testWidgets('a very long name truncates at 360 px instead of overflowing', (
    tester,
  ) async {
    final employee = testEmployee(
      id: 10,
      firstName: 'Venkata Subramanian',
      lastName: 'Lakshminarayanan',
      designation: 'Senior Operations Specialist',
      department: 'Operations',
      isLongServingActive: true,
    );
    await _pumpTile(tester, employee, width: 360);

    expect(tester.takeException(), isNull);
    final name = tester.widget<Text>(
      find.text('Venkata Subramanian Lakshminarayanan'),
    );
    expect(name.overflow, TextOverflow.ellipsis);
    expect(name.maxLines, 1);
    expect(_badge(employee), findsOneWidget);
  });
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (light, dark) = la > lb ? (la, lb) : (lb, la);
  return (light + 0.05) / (dark + 0.05);
}
