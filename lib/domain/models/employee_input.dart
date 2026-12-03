import 'employee.dart';

/// The seven editable fields sent with `POST` and `PUT`. Read-only fields
/// (`id`, `employee_code`, `full_name`, `years_of_service`,
/// `is_long_serving_active`) are never sent: the server works them out.
class EmployeeInput {
  const EmployeeInput({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.designation,
    required this.department,
    required this.dateOfJoining,
    required this.status,
  });

  /// Pre-fills the edit form.
  factory EmployeeInput.fromEmployee(Employee employee) => EmployeeInput(
    firstName: employee.firstName,
    lastName: employee.lastName,
    email: employee.email,
    designation: employee.designation,
    department: employee.department,
    dateOfJoining: employee.dateOfJoining,
    status: employee.status,
  );

  /// The JSON keys, in form order. Server validation errors use the same keys.
  static const fields = [
    'first_name',
    'last_name',
    'email',
    'designation',
    'department',
    'date_of_joining',
    'status',
  ];

  final String firstName;
  final String lastName;
  final String email;
  final String designation;
  final String department;

  /// A calendar date; only year, month and day are sent.
  final DateTime dateOfJoining;
  final EmployeeStatus status;

  Map<String, Object> toJson() => {
    'first_name': firstName,
    'last_name': lastName,
    'email': email,
    'designation': designation,
    'department': department,
    'date_of_joining': formatIsoDate(dateOfJoining),
    'status': status.toJson(),
  };
}

/// `YYYY-MM-DD`, the contract's date format.
String formatIsoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
