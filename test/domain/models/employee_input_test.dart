import 'package:employee_management/domain/models/employee.dart';
import 'package:employee_management/domain/models/employee_input.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_data.dart';

void main() {
  test('toJson has exactly the seven editable keys of the API', () {
    final input = EmployeeInput(
      firstName: 'Anita',
      lastName: 'Desai',
      email: 'anita.desai@example.com',
      designation: 'Product Manager',
      department: 'Product',
      dateOfJoining: DateTime(2019, 6, 7),
      status: EmployeeStatus.active,
    );

    expect(input.toJson(), {
      'first_name': 'Anita',
      'last_name': 'Desai',
      'email': 'anita.desai@example.com',
      'designation': 'Product Manager',
      'department': 'Product',
      'date_of_joining': '2019-06-07',
      'status': 'active',
    });
    expect(input.toJson().keys, EmployeeInput.fields);
  });

  test('never sends read-only fields', () {
    final json = EmployeeInput.fromEmployee(testEmployee()).toJson();

    for (final readOnly in [
      'id',
      'employee_code',
      'full_name',
      'years_of_service',
      'is_long_serving_active',
    ]) {
      expect(json.containsKey(readOnly), isFalse, reason: readOnly);
    }
  });

  test('fromEmployee copies every editable field', () {
    final employee = testEmployee(
      firstName: 'Meera',
      lastName: 'Iyer',
      designation: 'HR Manager',
      department: 'Human Resources',
      dateOfJoining: DateTime(2010, 1, 10),
      status: EmployeeStatus.inactive,
    );

    final input = EmployeeInput.fromEmployee(employee);

    expect(input.firstName, 'Meera');
    expect(input.lastName, 'Iyer');
    expect(input.email, employee.email);
    expect(input.designation, 'HR Manager');
    expect(input.department, 'Human Resources');
    expect(input.dateOfJoining, DateTime(2010, 1, 10));
    expect(input.status, EmployeeStatus.inactive);
  });

  test('formatIsoDate pads month and day', () {
    expect(formatIsoDate(DateTime(2026, 1, 5)), '2026-01-05');
    expect(formatIsoDate(DateTime(2021, 12, 31)), '2021-12-31');
  });
}
