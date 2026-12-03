import 'employee.dart';
import 'json_fields.dart';

/// `meta` in `GET /api/employees`.
class EmployeeListMeta {
  const EmployeeListMeta({
    required this.total,
    required this.activeCount,
    required this.longServingActiveCount,
    required this.longServiceThresholdYears,
    required this.asOf,
  });

  factory EmployeeListMeta.fromJson(Map<String, dynamic> json) {
    return EmployeeListMeta(
      total: readField<int>(json, 'total'),
      activeCount: readField<int>(json, 'active_count'),
      longServingActiveCount: readField<int>(json, 'long_serving_active_count'),
      longServiceThresholdYears: readField<int>(
        json,
        'long_service_threshold_years',
      ),
      asOf: readDate(json, 'as_of'),
    );
  }

  final int total;
  final int activeCount;
  final int longServingActiveCount;
  final int longServiceThresholdYears;
  final DateTime asOf;
}

/// The whole `GET /api/employees` response body.
class EmployeeList {
  const EmployeeList({required this.employees, required this.meta});

  factory EmployeeList.fromJson(Map<String, dynamic> json) {
    final data = readField<List<dynamic>>(json, 'data');
    final employees = [
      for (final (index, item) in data.indexed)
        if (item is Map<String, dynamic>)
          Employee.fromJson(item)
        else
          throw FormatException('data[$index] should be an object'),
    ];
    return EmployeeList(
      employees: List.unmodifiable(employees),
      meta: EmployeeListMeta.fromJson(readObject(json, 'meta')),
    );
  }

  /// In the order the API returned them; never re-sorted.
  final List<Employee> employees;
  final EmployeeListMeta meta;
}
