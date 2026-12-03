import 'json_fields.dart';

enum EmployeeStatus {
  active,
  inactive;

  /// Parses the contract value (`"active"` or `"inactive"`).
  ///
  /// Strict: any other value throws [FormatException].
  static EmployeeStatus fromJson(String value) => switch (value) {
    'active' => EmployeeStatus.active,
    'inactive' => EmployeeStatus.inactive,
    _ => throw FormatException('Unknown employee status: "$value"'),
  };

  /// The contract value, `"active"` or `"inactive"`.
  String toJson() => name;
}

/// One item of `data[]` in `GET /api/employees`.
class Employee {
  const Employee({
    required this.id,
    required this.employeeCode,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.email,
    required this.designation,
    required this.department,
    required this.dateOfJoining,
    required this.status,
    required this.yearsOfService,
    required this.isLongServingActive,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: readField<int>(json, 'id'),
      employeeCode: readField<String>(json, 'employee_code'),
      firstName: readField<String>(json, 'first_name'),
      lastName: readField<String>(json, 'last_name'),
      fullName: readField<String>(json, 'full_name'),
      email: readField<String>(json, 'email'),
      designation: readField<String>(json, 'designation'),
      department: readField<String>(json, 'department'),
      dateOfJoining: readDate(json, 'date_of_joining'),
      status: EmployeeStatus.fromJson(readField<String>(json, 'status')),
      yearsOfService: readField<int>(json, 'years_of_service'),
      isLongServingActive: readField<bool>(json, 'is_long_serving_active'),
    );
  }

  final int id;
  final String employeeCode;
  final String firstName;
  final String lastName;
  final String fullName;
  final String email;
  final String designation;
  final String department;
  final DateTime dateOfJoining;
  final EmployeeStatus status;
  final int yearsOfService;

  /// Computed by the backend. `true` means the row is shown in green.
  /// The app never recomputes this from dates or status.
  final bool isLongServingActive;
}
