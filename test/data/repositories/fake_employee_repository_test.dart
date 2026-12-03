import 'package:employee_management/data/exceptions.dart';
import 'package:employee_management/data/repositories/fake_employee_repository.dart';
import 'package:employee_management/domain/models/employee.dart';
import 'package:employee_management/domain/models/employee_input.dart';
import 'package:flutter_test/flutter_test.dart';

/// A new employee for the fixture, whose `as_of` is 2026-12-02.
EmployeeInput _input({
  String email = 'anita.desai@example.com',
  DateTime? joined,
  EmployeeStatus status = EmployeeStatus.active,
}) => EmployeeInput(
  firstName: 'Anita',
  lastName: 'Desai',
  email: email,
  designation: 'Product Manager',
  department: 'Product',
  dateOfJoining: joined ?? DateTime(2019, 6, 17),
  status: status,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('serves the bundled contract fixture', () async {
    final repository = FakeEmployeeRepository(delay: Duration.zero);

    final list = await repository.fetchEmployees();

    expect(list.employees, hasLength(12));
    expect(list.employees.where((e) => e.isLongServingActive), hasLength(5));
    expect(repository.fetchCount, 1);
  });

  test('throws the injected error', () {
    final repository = FakeEmployeeRepository(
      delay: Duration.zero,
      error: const NetworkException('offline'),
    );

    expect(repository.fetchEmployees(), throwsA(isA<NetworkException>()));
  });

  group('writes, in memory', () {
    test(
      'create assigns the next id and code and shows up in the list',
      () async {
        final repository = FakeEmployeeRepository(delay: Duration.zero);

        final created = await repository.createEmployee(_input());
        final list = await repository.fetchEmployees();

        expect(created.id, 13); // the fixture's highest id is 12
        expect(created.employeeCode, 'EMP-0013');
        expect(created.fullName, 'Anita Desai');
        expect(created.yearsOfService, 7);
        expect(created.isLongServingActive, isTrue);
        expect(list.employees.map((e) => e.id), contains(13));
        expect(list.meta.total, 13);
        expect(list.meta.longServingActiveCount, 6);
      },
    );

    test('keeps the API order: date of joining, then id', () async {
      final repository = FakeEmployeeRepository(delay: Duration.zero);

      await repository.createEmployee(_input(joined: DateTime(2011, 1, 1)));
      final dates = (await repository.fetchEmployees()).employees
          .map((e) => e.dateOfJoining)
          .toList();

      expect(dates, [...dates]..sort());
      expect(dates[1], DateTime(2011, 1, 1)); // after Meera (2010)
    });

    test(
      'simulates the strict five-year rule against the fixture as_of',
      () async {
        final repository = FakeEmployeeRepository(delay: Duration.zero);

        final exactlyFive = await repository.createEmployee(
          _input(email: 'five@example.com', joined: DateTime(2021, 12, 2)),
        );
        final justOver = await repository.createEmployee(
          _input(email: 'over@example.com', joined: DateTime(2021, 12, 1)),
        );
        final inactive = await repository.createEmployee(
          _input(
            email: 'inactive@example.com',
            joined: DateTime(2010, 1, 1),
            status: EmployeeStatus.inactive,
          ),
        );

        expect(exactlyFive.isLongServingActive, isFalse);
        expect(justOver.isLongServingActive, isTrue);
        expect(inactive.isLongServingActive, isFalse);
      },
    );

    test('a duplicate email, in any case, throws ValidationException', () {
      final repository = FakeEmployeeRepository(delay: Duration.zero);

      expect(
        repository.createEmployee(_input(email: 'PRIYA.SHARMA@example.com')),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.fieldErrors['email'],
            'email',
            ['The email has already been taken.'],
          ),
        ),
      );
    });

    test('update replaces the fields, keeps the code and recomputes', () async {
      final repository = FakeEmployeeRepository(delay: Duration.zero);
      final priya = (await repository.fetchEmployees()).employees.firstWhere(
        (e) => e.id == 2,
      );
      expect(priya.isLongServingActive, isTrue);

      final updated = await repository.updateEmployee(
        2,
        EmployeeInput(
          firstName: priya.firstName,
          lastName: priya.lastName,
          email: priya.email, // her own email is not "taken"
          designation: 'Director of Engineering',
          department: priya.department,
          dateOfJoining: priya.dateOfJoining,
          status: EmployeeStatus.inactive,
        ),
      );

      expect(updated.employeeCode, priya.employeeCode);
      expect(updated.designation, 'Director of Engineering');
      expect(updated.isLongServingActive, isFalse);
      expect(
        (await repository.fetchEmployees()).meta.longServingActiveCount,
        4,
      );
    });

    test('delete removes the employee; ids are never reused', () async {
      final repository = FakeEmployeeRepository(delay: Duration.zero);
      final created = await repository.createEmployee(_input());

      await repository.deleteEmployee(created.id);
      final again = await repository.createEmployee(_input());

      expect(
        (await repository.fetchEmployees()).employees.map((e) => e.id),
        isNot(contains(created.id)),
      );
      expect(again.id, greaterThan(created.id));
      expect(repository.writes, ['create', 'delete 13', 'create']);
    });

    test('an unknown id throws ApiException 404', () {
      final repository = FakeEmployeeRepository(delay: Duration.zero);

      expect(
        repository.deleteEmployee(999),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.message, 'message', 'Employee not found.'),
        ),
      );
    });

    test('throws the injected writeError from writes only', () async {
      final repository = FakeEmployeeRepository(
        delay: Duration.zero,
        writeError: const NetworkException('offline'),
      );

      await expectLater(
        repository.createEmployee(_input()),
        throwsA(isA<NetworkException>()),
      );
      expect((await repository.fetchEmployees()).employees, hasLength(12));
    });
  });
}
