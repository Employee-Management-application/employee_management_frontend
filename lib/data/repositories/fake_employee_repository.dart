import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/models/employee.dart';
import '../../domain/models/employee_input.dart';
import '../../domain/models/employee_list.dart';
import '../exceptions.dart';
import 'employee_repository.dart';

/// Serves the contract fixture so the app runs without the backend
/// (`--dart-define=USE_FAKE_API=true`), and keeps creates, updates and
/// deletes in memory.
///
/// Tests can inject [data] to return instead of the fixture, an [error] to
/// throw from [fetchEmployees], or a [writeError] to throw from the write
/// methods. All three are mutable so a test can switch from failing to
/// working.
class FakeEmployeeRepository implements EmployeeRepository {
  FakeEmployeeRepository({
    this.data,
    this.error,
    this.writeError,
    this.delay = const Duration(milliseconds: 400),
    AssetBundle? bundle,
  }) : _bundle = bundle ?? rootBundle;

  static const fixtureAsset = 'assets/fixtures/employees.json';

  final AssetBundle _bundle;

  /// Simulated latency, so loading and saving states are visible.
  final Duration delay;

  /// The current list: returned instead of the fixture when set, and
  /// replaced by every successful write.
  EmployeeList? data;

  /// Thrown by [fetchEmployees] instead of returning a list when set.
  Object? error;

  /// Thrown by [createEmployee], [updateEmployee] and [deleteEmployee] when set.
  Object? writeError;

  /// How many times [fetchEmployees] has been called.
  int fetchCount = 0;

  /// Calls to the write methods, e.g. `create`, `update 3`, `delete 3`.
  final List<String> writes = [];

  /// The highest id ever handed out, so deleted ids are never reused.
  int _lastId = 0;

  @override
  Future<EmployeeList> fetchEmployees() async {
    fetchCount++;
    await _wait();
    final error = this.error;
    if (error != null) throw error;
    return data ??= await _loadFixture();
  }

  @override
  Future<Employee> createEmployee(EmployeeInput input) async {
    writes.add('create');
    final list = await _beforeWrite();
    _validate(list, input);
    final id = ++_lastId;
    final employee = _build(
      id,
      'EMP-${id.toString().padLeft(4, '0')}',
      input,
      list.meta,
    );
    _save(list, [...list.employees, employee]);
    return employee;
  }

  @override
  Future<Employee> updateEmployee(int id, EmployeeInput input) async {
    writes.add('update $id');
    final list = await _beforeWrite();
    final existing = _find(list, id);
    _validate(list, input, ignoreId: id);
    final employee = _build(id, existing.employeeCode, input, list.meta);
    _save(list, [for (final e in list.employees) e.id == id ? employee : e]);
    return employee;
  }

  @override
  Future<void> deleteEmployee(int id) async {
    writes.add('delete $id');
    final list = await _beforeWrite();
    _find(list, id);
    _save(list, [
      for (final e in list.employees)
        if (e.id != id) e,
    ]);
  }

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }

  Future<EmployeeList> _beforeWrite() async {
    await _wait();
    final writeError = this.writeError;
    if (writeError != null) throw writeError;
    final list = data ??= await _loadFixture();
    for (final e in list.employees) {
      if (e.id > _lastId) _lastId = e.id;
    }
    return list;
  }

  Employee _find(EmployeeList list, int id) {
    for (final e in list.employees) {
      if (e.id == id) return e;
    }
    throw const ApiException(404, 'Employee not found.');
  }

  /// The server's checks that can fail on valid-looking input.
  void _validate(EmployeeList list, EmployeeInput input, {int? ignoreId}) {
    final email = input.email.trim().toLowerCase();
    final taken = list.employees.any(
      (e) => e.id != ignoreId && e.email.toLowerCase() == email,
    );
    if (taken) {
      const message = 'The email has already been taken.';
      throw const ValidationException(message, {
        'email': [message],
      });
    }
    if (input.dateOfJoining.isAfter(list.meta.asOf)) {
      const message =
          'The date of joining field must be a date before or equal to today.';
      throw const ValidationException(message, {
        'date_of_joining': [message],
      });
    }
  }

  /// Builds the stored employee. Fake mode has no server, so this stands in
  /// for it: it works out `years_of_service` and `is_long_serving_active`
  /// with the server's rule, using the fixture's `as_of` as
  /// today. This is the only place in the app that calculates the rule;
  /// views and view models only ever read the flag.
  static Employee _build(
    int id,
    String code,
    EmployeeInput input,
    EmployeeListMeta meta,
  ) {
    final today = meta.asOf;
    final joined = input.dateOfJoining;
    var years = today.year - joined.year;
    if (today.month < joined.month ||
        (today.month == joined.month && today.day < joined.day)) {
      years--;
    }
    // DateTime rolls 29 February over to 1 March, like Carbon's subYears().
    final threshold = DateTime(
      today.year - meta.longServiceThresholdYears,
      today.month,
      today.day,
    );
    final firstName = input.firstName.trim();
    final lastName = input.lastName.trim();
    return Employee(
      id: id,
      employeeCode: code,
      firstName: firstName,
      lastName: lastName,
      fullName: '$firstName $lastName',
      email: input.email.trim().toLowerCase(),
      designation: input.designation.trim(),
      department: input.department.trim(),
      dateOfJoining: joined,
      status: input.status,
      yearsOfService: joined.isAfter(today) ? 0 : years,
      isLongServingActive:
          input.status == EmployeeStatus.active && joined.isBefore(threshold),
    );
  }

  /// Replaces [data], keeping the API order (date of joining, then id) and
  /// recounting `meta`.
  void _save(EmployeeList list, List<Employee> employees) {
    final sorted = [...employees]
      ..sort((a, b) {
        final byDate = a.dateOfJoining.compareTo(b.dateOfJoining);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    data = EmployeeList(
      employees: List.unmodifiable(sorted),
      meta: EmployeeListMeta(
        total: sorted.length,
        activeCount: sorted
            .where((e) => e.status == EmployeeStatus.active)
            .length,
        longServingActiveCount: sorted
            .where((e) => e.isLongServingActive)
            .length,
        longServiceThresholdYears: list.meta.longServiceThresholdYears,
        asOf: list.meta.asOf,
      ),
    );
  }

  Future<EmployeeList> _loadFixture() async {
    final json = jsonDecode(await _bundle.loadString(fixtureAsset));
    return EmployeeList.fromJson(json as Map<String, dynamic>);
  }
}
