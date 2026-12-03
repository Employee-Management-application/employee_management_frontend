import 'package:employee_management/data/exceptions.dart';
import 'package:employee_management/data/repositories/fake_employee_repository.dart';
import 'package:employee_management/domain/models/employee.dart';
import 'package:employee_management/domain/models/employee_input.dart';
import 'package:employee_management/ui/employees/view_models/employee_form_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_data.dart';

final _today = DateTime(2026, 12, 2);

FakeEmployeeRepository _repository({Object? writeError}) =>
    FakeEmployeeRepository(
      data: fixtureEmployeeList(),
      delay: Duration.zero,
      writeError: writeError,
    );

EmployeeFormViewModel _viewModel(
  FakeEmployeeRepository repository, {
  Employee? employee,
}) => EmployeeFormViewModel(
  repository,
  employee: employee,
  departmentSuggestions: const ['Engineering', 'Finance'],
  today: _today,
);

/// Types a valid new employee into [viewModel], as the form would.
void _fill(
  EmployeeFormViewModel viewModel, {
  String firstName = 'Anita',
  String email = 'anita.desai@example.com',
}) {
  viewModel
    ..setText(EmployeeFormField.firstName, firstName)
    ..setText(EmployeeFormField.lastName, 'Desai')
    ..setText(EmployeeFormField.email, email)
    ..setText(EmployeeFormField.designation, 'Product Manager')
    ..setText(EmployeeFormField.department, 'Product')
    ..setDateOfJoining(DateTime(2019, 6, 17));
}

Employee _priya() =>
    fixtureEmployeeList().employees.firstWhere((e) => e.id == 2);

void main() {
  test('the fields use the contract keys, in order', () {
    expect(
      EmployeeFormField.values.map((f) => f.apiName),
      EmployeeInput.fields,
    );
  });

  group('add mode', () {
    test('starts empty and Active', () {
      final viewModel = _viewModel(_repository());

      expect(viewModel.isEditing, isFalse);
      expect(viewModel.title, 'Add employee');
      expect(viewModel.saveLabel, 'Add employee');
      expect(viewModel.employeeCode, isNull);
      expect(viewModel.text(EmployeeFormField.firstName), isEmpty);
      expect(viewModel.dateOfJoining, isNull);
      expect(viewModel.dateOfJoiningText, isEmpty);
      expect(viewModel.status, EmployeeStatus.active);
    });

    test('save creates the employee and returns "added"', () async {
      final repository = _repository();
      final viewModel = _viewModel(repository);
      _fill(viewModel);
      final saving = <bool>[];
      viewModel.addListener(() => saving.add(viewModel.isSaving));

      final result = await viewModel.save();

      expect(result?.outcome, EmployeeFormOutcome.added);
      expect(result?.message, 'Anita Desai added');
      expect(repository.writes, ['create']);
      expect(saving, [true, false]);
      expect(viewModel.fieldErrors, isEmpty);
      expect(viewModel.takeGeneralError(), isNull);
    });

    test('the input is trimmed before it is sent', () async {
      final repository = _repository();
      final viewModel = _viewModel(repository);
      _fill(viewModel, firstName: '  Anita ', email: ' anita@example.com ');

      await viewModel.save();

      final created = repository.data!.employees.firstWhere(
        (e) => e.email == 'anita@example.com',
      );
      expect(created.firstName, 'Anita');
      expect(created.dateOfJoining, DateTime(2019, 6, 17));
    });
  });

  group('validation', () {
    test('an empty form gets a message per field and sends nothing', () async {
      final repository = _repository();
      final viewModel = _viewModel(repository);
      var notified = 0;
      viewModel.addListener(() => notified++);

      final result = await viewModel.save();

      expect(result, isNull);
      expect(repository.writes, isEmpty);
      expect(notified, 1);
      expect(viewModel.fieldErrors, {
        EmployeeFormField.firstName: 'First name is required.',
        EmployeeFormField.lastName: 'Last name is required.',
        EmployeeFormField.email: 'Email is required.',
        EmployeeFormField.designation: 'Designation is required.',
        EmployeeFormField.department: 'Department is required.',
        EmployeeFormField.dateOfJoining: 'Date of joining is required.',
      });
    });

    test('blank text counts as empty', () async {
      final viewModel = _viewModel(_repository());
      _fill(viewModel, firstName: '   ');

      await viewModel.save();

      expect(
        viewModel.errorFor(EmployeeFormField.firstName),
        'First name is required.',
      );
    });

    test('the email must look like an email', () async {
      final repository = _repository();
      final viewModel = _viewModel(repository);
      _fill(viewModel, email: 'not-an-email');

      await viewModel.save();

      expect(
        viewModel.errorFor(EmployeeFormField.email),
        'Enter a valid email address.',
      );
      expect(repository.writes, isEmpty);
    });

    test('text fields allow 100 characters and email 191', () async {
      final viewModel = _viewModel(_repository());
      _fill(viewModel, firstName: 'a' * 101, email: '${'a' * 180}@example.com');

      await viewModel.save();

      expect(viewModel.fieldErrors, {
        EmployeeFormField.firstName:
            'First name must be at most 100 characters.',
        EmployeeFormField.email: 'Email must be at most 191 characters.',
      });

      viewModel
        ..setText(EmployeeFormField.firstName, 'a' * 100)
        ..setText(EmployeeFormField.email, '${'a' * 179}@example.com');
      expect(await viewModel.save(), isNotNull);
    });

    test('changing a field clears only its own error', () async {
      final viewModel = _viewModel(_repository());
      await viewModel.save();
      var notified = 0;
      viewModel.addListener(() => notified++);

      viewModel.setText(EmployeeFormField.firstName, 'A');
      viewModel.setDateOfJoining(DateTime(2020));

      expect(viewModel.errorFor(EmployeeFormField.firstName), isNull);
      expect(viewModel.errorFor(EmployeeFormField.dateOfJoining), isNull);
      expect(viewModel.errorFor(EmployeeFormField.lastName), isNotNull);
      expect(notified, 2);
    });

    test('typing in a field without an error does not notify', () {
      final viewModel = _viewModel(_repository());
      var notified = 0;
      viewModel.addListener(() => notified++);

      viewModel.setText(EmployeeFormField.firstName, 'Anita');

      expect(viewModel.text(EmployeeFormField.firstName), 'Anita');
      expect(notified, 0);
    });
  });

  group('server errors', () {
    test('a 422 puts the first message under its field', () async {
      final viewModel = _viewModel(_repository());
      _fill(viewModel, email: 'priya.sharma@example.com');

      final result = await viewModel.save();

      expect(result, isNull);
      expect(viewModel.fieldErrors, {
        EmployeeFormField.email: 'The email has already been taken.',
      });
      expect(viewModel.takeGeneralError(), isNull);

      viewModel.setText(EmployeeFormField.email, 'anita@example.com');
      expect(viewModel.fieldErrors, isEmpty);
    });

    test('a 422 for an unknown field goes to the SnackBar instead', () async {
      final viewModel = _viewModel(
        _repository(
          writeError: const ValidationException('Invalid.', {
            'salary': ['Salary is not allowed.'],
          }),
        ),
      );
      _fill(viewModel);

      await viewModel.save();

      expect(viewModel.fieldErrors, isEmpty);
      expect(viewModel.takeGeneralError(), 'Salary is not allowed.');
      expect(viewModel.takeGeneralError(), isNull, reason: 'shown only once');
    });

    test('a network error is reported once and saving stops', () async {
      final viewModel = _viewModel(
        _repository(writeError: const NetworkException('offline')),
      );
      _fill(viewModel);

      final result = await viewModel.save();

      expect(result, isNull);
      expect(viewModel.isSaving, isFalse);
      expect(viewModel.takeGeneralError(), 'offline');
      expect(
        viewModel.text(EmployeeFormField.email),
        'anita.desai@example.com',
      );
    });

    test('a 404 while editing returns "gone"', () async {
      final viewModel = _viewModel(
        _repository(),
        employee: testEmployee(id: 999),
      );

      final result = await viewModel.save();

      expect(result?.outcome, EmployeeFormOutcome.gone);
      expect(result?.message, 'This employee no longer exists.');
      expect(viewModel.takeGeneralError(), isNull);
    });
  });

  group('edit mode', () {
    test('is filled in from the employee', () {
      final viewModel = _viewModel(_repository(), employee: _priya());

      expect(viewModel.isEditing, isTrue);
      expect(viewModel.title, 'Edit employee');
      expect(viewModel.saveLabel, 'Save changes');
      expect(viewModel.employeeCode, 'EMP-0002');
      expect(viewModel.text(EmployeeFormField.firstName), 'Priya');
      expect(viewModel.text(EmployeeFormField.department), 'Engineering');
      expect(viewModel.dateOfJoining, DateTime(2017, 4, 10));
      expect(viewModel.dateOfJoiningText, '10 Apr 2017');
      expect(viewModel.status, EmployeeStatus.active);
    });

    test('save updates that employee and returns "updated"', () async {
      final repository = _repository();
      final viewModel = _viewModel(repository, employee: _priya());

      viewModel
        ..setText(EmployeeFormField.designation, 'Director')
        ..setStatus(EmployeeStatus.inactive);
      final result = await viewModel.save();

      expect(result?.outcome, EmployeeFormOutcome.updated);
      expect(result?.message, 'Priya Sharma updated');
      expect(repository.writes, ['update 2']);
      final updated = repository.data!.employees.firstWhere((e) => e.id == 2);
      expect(updated.designation, 'Director');
      expect(updated.status, EmployeeStatus.inactive);
    });

    test('the delete dialog names the employee and the code', () {
      final viewModel = _viewModel(_repository(), employee: _priya());

      expect(viewModel.deleteTitle, 'Delete Priya Sharma?');
      expect(
        viewModel.deleteMessage,
        "This permanently removes Priya Sharma (EMP-0002). This can't be "
        'undone.',
      );
    });

    test('delete removes the employee and returns "deleted"', () async {
      final repository = _repository();
      final viewModel = _viewModel(repository, employee: _priya());

      final result = await viewModel.delete();

      expect(result?.outcome, EmployeeFormOutcome.deleted);
      expect(result?.message, 'Priya Sharma deleted');
      expect(repository.writes, ['delete 2']);
    });

    test('a failed delete keeps the form open and reports the error', () async {
      final viewModel = _viewModel(
        _repository(writeError: const NetworkException('offline')),
        employee: _priya(),
      );

      expect(await viewModel.delete(), isNull);
      expect(viewModel.takeGeneralError(), 'offline');
    });

    test('delete does nothing in add mode', () async {
      final repository = _repository();

      expect(await _viewModel(repository).delete(), isNull);
      expect(repository.writes, isEmpty);
    });
  });

  group('date of joining', () {
    test('today drops the time of day', () {
      final viewModel = EmployeeFormViewModel(
        _repository(),
        today: DateTime(2026, 12, 2, 18, 45),
      );

      expect(viewModel.today, DateTime(2026, 12, 2));
    });

    test('the picker opens at today, then at the picked date', () {
      final viewModel = _viewModel(_repository());
      expect(viewModel.initialPickerDate, _today);
      expect(viewModel.firstPickerDate, DateTime(1950));

      viewModel.setDateOfJoining(DateTime(2019, 6, 17, 9, 30));

      expect(viewModel.dateOfJoining, DateTime(2019, 6, 17));
      expect(viewModel.dateOfJoiningText, '17 Jun 2019');
      expect(viewModel.initialPickerDate, DateTime(2019, 6, 17));
    });

    test('the picker never opens after today', () {
      final viewModel = _viewModel(_repository());

      viewModel.setDateOfJoining(DateTime(2030));

      expect(viewModel.initialPickerDate, _today);
    });

    test('the picker reaches back to an employee who joined before 1950', () {
      final viewModel = _viewModel(
        _repository(),
        employee: testEmployee(dateOfJoining: DateTime(1948, 3, 1)),
      );

      expect(viewModel.firstPickerDate, DateTime(1948, 3, 1));
    });
  });

  test('status changes notify', () {
    final viewModel = _viewModel(_repository());
    var notified = 0;
    viewModel.addListener(() => notified++);

    viewModel.setStatus(EmployeeStatus.inactive);

    expect(viewModel.status, EmployeeStatus.inactive);
    expect(notified, 1);
  });

  test('department suggestions ignore case and skip an exact match', () {
    final viewModel = _viewModel(_repository());

    expect(viewModel.departmentOptions(''), ['Engineering', 'Finance']);
    expect(viewModel.departmentOptions('ENG'), ['Engineering']);
    expect(viewModel.departmentOptions(' fin '), ['Finance']);
    expect(viewModel.departmentOptions('engineering'), isEmpty);
    expect(viewModel.departmentOptions('Sales'), isEmpty);
  });
}
