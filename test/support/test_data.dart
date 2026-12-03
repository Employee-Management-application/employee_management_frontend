import 'dart:convert';
import 'dart:io';

import 'package:employee_management/domain/models/employee.dart';
import 'package:employee_management/domain/models/employee_list.dart';

/// The contract fixture, read from disk (no asset bundle needed).
EmployeeList fixtureEmployeeList() => EmployeeList.fromJson(
  jsonDecode(File('assets/fixtures/employees.json').readAsStringSync())
      as Map<String, dynamic>,
);

Employee testEmployee({
  int id = 1,
  String firstName = 'Arjun',
  String lastName = 'Mehta',
  String? fullName,
  String designation = 'Senior Accountant',
  String department = 'Finance',
  DateTime? dateOfJoining,
  EmployeeStatus status = EmployeeStatus.active,
  int yearsOfService = 10,
  bool isLongServingActive = false,
}) => Employee(
  id: id,
  employeeCode: 'EMP-${id.toString().padLeft(4, '0')}',
  firstName: firstName,
  lastName: lastName,
  fullName: fullName ?? '$firstName $lastName',
  email: '${firstName.toLowerCase()}.${lastName.toLowerCase()}@example.com',
  designation: designation,
  department: department,
  dateOfJoining: dateOfJoining ?? DateTime(2016, 1, 18),
  status: status,
  yearsOfService: yearsOfService,
  isLongServingActive: isLongServingActive,
);

EmployeeList testEmployeeList(List<Employee> employees) => EmployeeList(
  employees: employees,
  meta: EmployeeListMeta(
    total: employees.length,
    activeCount: employees
        .where((e) => e.status == EmployeeStatus.active)
        .length,
    longServingActiveCount: employees
        .where((e) => e.isLongServingActive)
        .length,
    longServiceThresholdYears: 5,
    asOf: DateTime(2026, 12, 2),
  ),
);
