import 'package:employee_management/data/exceptions.dart';
import 'package:employee_management/data/repositories/fake_employee_repository.dart';
import 'package:employee_management/domain/models/employee.dart';
import 'package:employee_management/ui/core/themes/app_theme.dart';
import 'package:employee_management/ui/employees/view_models/employee_form_view_model.dart';
import 'package:employee_management/ui/employees/views/employee_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/form_helpers.dart';
import '../../../support/test_data.dart';

/// Records what the form popped with, and the view model it was given.
class _Host {
  EmployeeFormResult? result;
  bool popped = false;
  EmployeeFormViewModel? viewModel;
}

final _today = DateTime(2026, 12, 2);

Employee _priya() =>
    fixtureEmployeeList().employees.firstWhere((e) => e.id == 2);

/// Pushes the form from a host page, like the list screen does.
Future<_Host> _pumpForm(
  WidgetTester tester,
  FakeEmployeeRepository repository, {
  Employee? employee,
}) async {
  tester.view.physicalSize = const Size(1280, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final host = _Host();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                final viewModel = host.viewModel = EmployeeFormViewModel(
                  repository,
                  employee: employee,
                  departmentSuggestions: const ['Engineering', 'Finance'],
                  today: _today,
                );
                host.result = await Navigator.of(context)
                    .push<EmployeeFormResult>(
                      MaterialPageRoute(
                        builder: (_) =>
                            EmployeeFormScreen(viewModel: viewModel),
                      ),
                    );
                host.popped = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return host;
}

FakeEmployeeRepository _repository({
  Duration delay = Duration.zero,
  Object? writeError,
}) => FakeEmployeeRepository(
  data: fixtureEmployeeList(),
  delay: delay,
  writeError: writeError,
);

String? _text(WidgetTester tester, String field) => tester
    .widget<TextField>(
      find.descendant(of: formField(field), matching: find.byType(TextField)),
    )
    .controller
    ?.text;

void main() {
  group('add mode', () {
    testWidgets('starts empty, Active, without a delete button', (
      tester,
    ) async {
      await _pumpForm(tester, _repository());

      expect(find.widgetWithText(AppBar, 'Add employee'), findsOneWidget);
      expect(_text(tester, 'first_name'), isEmpty);
      expect(formField('delete'), findsNothing);
      expect(
        tester
            .widget<SegmentedButton<EmployeeStatus>>(formField('status'))
            .selected,
        {EmployeeStatus.active},
      );
    });

    testWidgets('an empty form shows the required messages and sends nothing', (
      tester,
    ) async {
      final repository = _repository();
      await _pumpForm(tester, repository);

      await tapSave(tester);

      for (final message in [
        'First name is required.',
        'Last name is required.',
        'Email is required.',
        'Designation is required.',
        'Department is required.',
        'Date of joining is required.',
      ]) {
        expect(find.text(message), findsOneWidget, reason: message);
      }
      expect(repository.writes, isEmpty);
    });

    testWidgets('a required message goes away once that field changes', (
      tester,
    ) async {
      await _pumpForm(tester, _repository());
      await tapSave(tester);

      await tester.enterText(formField('first_name'), 'A');
      await tester.pump();

      expect(find.text('First name is required.'), findsNothing);
      expect(find.text('Last name is required.'), findsOneWidget);
    });

    testWidgets('picking a department suggestion fills the field', (
      tester,
    ) async {
      final repository = _repository();
      await _pumpForm(tester, repository);
      await fillEmployeeForm(tester);
      await tester.enterText(formField('department'), 'eng');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Engineering'));
      await tester.pumpAndSettle();
      await pickJoiningDate(tester, '06/17/2019');
      await tapSave(tester);

      final created = repository.data!.employees.firstWhere(
        (e) => e.email == 'anita.desai@example.com',
      );
      expect(created.department, 'Engineering');
    });

    testWidgets('an invalid email is rejected before anything is sent', (
      tester,
    ) async {
      final repository = _repository();
      await _pumpForm(tester, repository);
      await fillEmployeeForm(tester, email: 'not-an-email');
      await pickJoiningDate(tester, '06/17/2019');

      await tapSave(tester);

      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(repository.writes, isEmpty);
    });

    testWidgets('the date picker cannot go past today', (tester) async {
      await _pumpForm(tester, _repository());

      await tester.tap(formField('date_of_joining'));
      await tester.pumpAndSettle();

      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.lastDate, _today);
    });

    testWidgets('saving creates the employee and pops with "added"', (
      tester,
    ) async {
      final repository = _repository();
      final host = await _pumpForm(tester, repository);
      await fillEmployeeForm(tester, firstName: '  Anita ');
      await pickJoiningDate(tester, '06/17/2019');
      expect(_text(tester, 'date_of_joining'), '17 Jun 2019');

      await tapSave(tester);

      expect(repository.writes, ['create']);
      expect(host.result?.outcome, EmployeeFormOutcome.added);
      expect(host.result?.message, 'Anita Desai added');
      final created = repository.data!.employees.firstWhere(
        (e) => e.email == 'anita.desai@example.com',
      );
      expect(created.firstName, 'Anita', reason: 'input is trimmed');
      expect(created.dateOfJoining, DateTime(2019, 6, 17));
    });

    testWidgets('a server 422 shows under Email and keeps the form open', (
      tester,
    ) async {
      final host = await _pumpForm(tester, _repository());
      await fillEmployeeForm(tester, email: 'priya.sharma@example.com');
      await pickJoiningDate(tester, '06/17/2019');

      await tapSave(tester);

      expect(
        find.descendant(
          of: formField('email'),
          matching: find.text('The email has already been taken.'),
        ),
        findsOneWidget,
      );
      expect(host.popped, isFalse);
      expect(_text(tester, 'first_name'), 'Anita');

      await tester.enterText(formField('email'), 'anita@example.com');
      await tester.pump();
      expect(find.text('The email has already been taken.'), findsNothing);
    });

    testWidgets('Save is disabled while saving', (tester) async {
      await _pumpForm(
        tester,
        _repository(delay: const Duration(milliseconds: 400)),
      );
      await fillEmployeeForm(tester);
      await pickJoiningDate(tester, '06/17/2019');

      await tester.ensureVisible(formField('save'));
      await tester.tap(formField('save'));
      await tester.pump();

      expect(tester.widget<FilledButton>(formField('save')).onPressed, isNull);

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    });

    testWidgets('a network error shows a SnackBar and keeps the input', (
      tester,
    ) async {
      final host = await _pumpForm(
        tester,
        _repository(writeError: const NetworkException('offline')),
      );
      await fillEmployeeForm(tester);
      await pickJoiningDate(tester, '06/17/2019');

      await tapSave(tester);

      expect(find.widgetWithText(SnackBar, 'offline'), findsOneWidget);
      expect(host.popped, isFalse);
      expect(_text(tester, 'email'), 'anita.desai@example.com');
    });
  });

  testWidgets('closing the form disposes its view model', (tester) async {
    final host = await _pumpForm(tester, _repository());

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(host.popped, isTrue);
    expect(host.result, isNull);
    expect(() => host.viewModel!.addListener(() {}), throwsFlutterError);
  });

  group('edit mode', () {
    testWidgets('is pre-filled and shows the employee code', (tester) async {
      await _pumpForm(tester, _repository(), employee: _priya());

      expect(find.widgetWithText(AppBar, 'Edit employee'), findsOneWidget);
      expect(
        find.text('Employee code EMP-0002', findRichText: true),
        findsOneWidget,
      );
      expect(_text(tester, 'first_name'), 'Priya');
      expect(_text(tester, 'email'), 'priya.sharma@example.com');
      expect(_text(tester, 'department'), 'Engineering');
      expect(_text(tester, 'date_of_joining'), '10 Apr 2017');
      expect(formField('delete'), findsOneWidget);
    });

    testWidgets('saving updates and pops with "updated"', (tester) async {
      final repository = _repository();
      final host = await _pumpForm(tester, repository, employee: _priya());

      await tester.enterText(formField('designation'), 'Director');
      await tester.tap(find.text('Inactive'));
      await tapSave(tester);

      expect(repository.writes, ['update 2']);
      expect(host.result?.message, 'Priya Sharma updated');
      final updated = repository.data!.employees.firstWhere((e) => e.id == 2);
      expect(updated.designation, 'Director');
      expect(updated.status, EmployeeStatus.inactive);
    });

    testWidgets('delete asks first, and Cancel deletes nothing', (
      tester,
    ) async {
      final repository = _repository();
      final host = await _pumpForm(tester, repository, employee: _priya());

      await tester.tap(formField('delete'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Priya Sharma?'), findsOneWidget);
      expect(
        find.textContaining("(EMP-0002). This can't be undone."),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      expect(repository.writes, isEmpty);
      expect(host.popped, isFalse);
    });

    testWidgets('confirming deletes and pops with "deleted"', (tester) async {
      final repository = _repository();
      final host = await _pumpForm(tester, repository, employee: _priya());

      await tester.tap(formField('delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('delete-confirm-button')));
      await tester.pumpAndSettle();

      expect(repository.writes, ['delete 2']);
      expect(host.result?.outcome, EmployeeFormOutcome.deleted);
      expect(host.result?.message, 'Priya Sharma deleted');
    });

    testWidgets('a 404 goes back to the list with "no longer exists"', (
      tester,
    ) async {
      final host = await _pumpForm(
        tester,
        _repository(),
        employee: testEmployee(id: 999),
      );

      await tapSave(tester);

      expect(host.result?.outcome, EmployeeFormOutcome.gone);
      expect(host.result?.message, 'This employee no longer exists.');
    });
  });
}
