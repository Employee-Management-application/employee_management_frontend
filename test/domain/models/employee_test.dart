import 'dart:convert';
import 'dart:io';

import 'package:employee_management/domain/models/employee.dart';
import 'package:employee_management/domain/models/employee_list.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _readFixture() =>
    jsonDecode(File('assets/fixtures/employees.json').readAsStringSync())
        as Map<String, dynamic>;

Map<String, dynamic> _validEmployeeJson() => {
  'id': 1,
  'employee_code': 'EMP-0001',
  'first_name': 'Arjun',
  'last_name': 'Mehta',
  'full_name': 'Arjun Mehta',
  'email': 'arjun.mehta@example.com',
  'designation': 'Senior Accountant',
  'department': 'Finance',
  'date_of_joining': '2016-01-18',
  'status': 'inactive',
  'years_of_service': 10,
  'is_long_serving_active': false,
};

void main() {
  group('EmployeeList.fromJson with the contract fixture', () {
    late EmployeeList list;

    setUp(() => list = EmployeeList.fromJson(_readFixture()));

    test('loads all 12 employees in API order', () {
      expect(list.employees, hasLength(12));
      expect(list.employees.map((e) => e.id), [
        8,
        9,
        12,
        1,
        2,
        10,
        5,
        3,
        6,
        11,
        4,
        7,
      ]);
    });

    test('exactly 5 employees are long-serving active', () {
      final highlighted = list.employees.where((e) => e.isLongServingActive);
      expect(highlighted.map((e) => e.fullName), [
        'Vikram Singh',
        'Ananya Rao',
        'Priya Sharma',
        'Venkata Subramanian Lakshminarayanan',
        'Karan Patel',
      ]);
    });

    test('counts agree with meta', () {
      final meta = list.meta;
      expect(meta.total, list.employees.length);
      expect(
        meta.activeCount,
        list.employees.where((e) => e.status == EmployeeStatus.active).length,
      );
      expect(
        meta.longServingActiveCount,
        list.employees.where((e) => e.isLongServingActive).length,
      );
      expect(meta.total, 12);
      expect(meta.activeCount, 9);
      expect(meta.longServingActiveCount, 5);
      expect(meta.longServiceThresholdYears, 5);
    });

    test('dates parse as calendar dates', () {
      expect(list.meta.asOf, DateTime(2026, 12, 2));
      expect(list.employees.first.dateOfJoining, DateTime(2010, 1, 10));
      expect(list.employees.last.dateOfJoining, DateTime(2026, 12, 2));
    });

    test('maps every snake_case field to the model', () {
      final arjun = list.employees.singleWhere((e) => e.id == 1);
      expect(arjun.employeeCode, 'EMP-0001');
      expect(arjun.firstName, 'Arjun');
      expect(arjun.lastName, 'Mehta');
      expect(arjun.fullName, 'Arjun Mehta');
      expect(arjun.email, 'arjun.mehta@example.com');
      expect(arjun.designation, 'Senior Accountant');
      expect(arjun.department, 'Finance');
      expect(arjun.dateOfJoining, DateTime(2016, 1, 18));
      expect(arjun.status, EmployeeStatus.inactive);
      expect(arjun.yearsOfService, 10);
      expect(arjun.isLongServingActive, isFalse);
    });
  });

  group('Employee.fromJson is strict', () {
    test('parses a valid item', () {
      expect(Employee.fromJson(_validEmployeeJson()).id, 1);
    });

    test('a missing field throws FormatException', () {
      final json = _validEmployeeJson()..remove('is_long_serving_active');
      expect(() => Employee.fromJson(json), throwsFormatException);
    });

    test('an unknown status throws FormatException', () {
      final json = _validEmployeeJson()..['status'] = 'on_leave';
      expect(() => Employee.fromJson(json), throwsFormatException);
    });

    test('a number sent as a string throws FormatException', () {
      final json = _validEmployeeJson()..['years_of_service'] = '10';
      expect(() => Employee.fromJson(json), throwsFormatException);
    });

    test('a null field throws FormatException', () {
      final json = _validEmployeeJson()..['email'] = null;
      expect(() => Employee.fromJson(json), throwsFormatException);
    });

    test('a badly formatted or impossible date throws FormatException', () {
      for (final date in ['02-12-2026', '2026-12-02T00:00:00Z', '2021-02-30']) {
        final json = _validEmployeeJson()..['date_of_joining'] = date;
        expect(() => Employee.fromJson(json), throwsFormatException);
      }
    });
  });

  group('EmployeeList.fromJson is strict', () {
    test('an empty list parses with zero counts', () {
      final list = EmployeeList.fromJson({
        'data': <dynamic>[],
        'meta': {
          'total': 0,
          'active_count': 0,
          'long_serving_active_count': 0,
          'long_service_threshold_years': 5,
          'as_of': '2026-12-02',
        },
      });
      expect(list.employees, isEmpty);
      expect(list.meta.total, 0);
    });

    test('missing meta throws FormatException', () {
      final json = _readFixture()..remove('meta');
      expect(() => EmployeeList.fromJson(json), throwsFormatException);
    });

    test('a non-object item in data throws FormatException', () {
      final json = _readFixture()..['data'] = <dynamic>[42];
      expect(() => EmployeeList.fromJson(json), throwsFormatException);
    });
  });
}
