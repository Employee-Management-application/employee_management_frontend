import 'dart:convert';
import 'dart:io';

import 'package:employee_management/data/exceptions.dart';
import 'package:employee_management/data/repositories/api_employee_repository.dart';
import 'package:employee_management/domain/models/employee.dart';
import 'package:employee_management/domain/models/employee_input.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _baseUrl = 'http://localhost:8000/api';

String _fixtureBody() =>
    File('assets/fixtures/employees.json').readAsStringSync();

/// A `201 Created` response as the API sends it.
const _createdBody = '''
{
  "data": {
    "id": 30,
    "employee_code": "EMP-0030",
    "first_name": "Anita",
    "last_name": "Desai",
    "full_name": "Anita Desai",
    "email": "anita.desai@example.com",
    "designation": "Product Manager",
    "department": "Product",
    "date_of_joining": "2019-06-17",
    "status": "active",
    "years_of_service": 7,
    "is_long_serving_active": true
  }
}
''';

ApiEmployeeRepository _repository(
  MockClientHandler handler, {
  Duration timeout = const Duration(seconds: 10),
}) => ApiEmployeeRepository(MockClient(handler), _baseUrl, timeout: timeout);

void main() {
  test('GETs <baseUrl>/employees with Accept: application/json', () async {
    late http.Request captured;
    final repository = _repository((request) async {
      captured = request;
      return http.Response(_fixtureBody(), 200);
    });

    await repository.fetchEmployees();

    expect(captured.method, 'GET');
    expect(captured.url, Uri.parse('$_baseUrl/employees'));
    expect(captured.headers['Accept'], 'application/json');
  });

  test('200 parses the body into an EmployeeList', () async {
    final repository = _repository(
      (_) async => http.Response(
        _fixtureBody(),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );

    final list = await repository.fetchEmployees();

    expect(list.employees, hasLength(12));
    expect(list.meta.longServingActiveCount, 5);
  });

  test('decodes the body as UTF-8 even without a charset', () async {
    final body = jsonDecode(_fixtureBody()) as Map<String, dynamic>;
    (body['data'] as List).first['full_name'] = 'Zoë Ångström';
    final repository = _repository(
      (_) async => http.Response.bytes(utf8.encode(jsonEncode(body)), 200),
    );

    final list = await repository.fetchEmployees();

    expect(list.employees.first.fullName, 'Zoë Ångström');
  });

  test('500 with {"message"} throws ApiException carrying that message', () {
    final repository = _repository(
      (_) async => http.Response(jsonEncode({'message': 'Server Error'}), 500),
    );

    expect(
      repository.fetchEmployees(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 500)
            .having((e) => e.message, 'message', 'Server Error'),
      ),
    );
  });

  test('non-2xx without a JSON message throws ApiException', () {
    final repository = _repository(
      (_) async => http.Response('<html>Not Found</html>', 404),
    );

    expect(
      repository.fetchEmployees(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 404)
            .having((e) => e.message, 'message', contains('HTTP 404')),
      ),
    );
  });

  test('ClientException throws NetworkException naming the base URL', () {
    final repository = _repository(
      (_) async => throw http.ClientException('Connection refused'),
    );

    expect(
      repository.fetchEmployees(),
      throwsA(
        isA<NetworkException>().having(
          (e) => e.message,
          'message',
          "Can't reach the server at $_baseUrl. Is the backend running?",
        ),
      ),
    );
  });

  test('a timeout throws NetworkException', () {
    final repository = _repository((_) async {
      await Future<void>.delayed(const Duration(seconds: 1));
      return http.Response(_fixtureBody(), 200);
    }, timeout: const Duration(milliseconds: 10));

    expect(repository.fetchEmployees(), throwsA(isA<NetworkException>()));
  });

  test('a body that is not JSON throws ApiException', () {
    final repository = _repository((_) async => http.Response('not json', 200));

    expect(repository.fetchEmployees(), throwsA(isA<ApiException>()));
  });

  group('writes (contract v1.1)', () {
    final input = EmployeeInput(
      firstName: 'Anita',
      lastName: 'Desai',
      email: 'anita.desai@example.com',
      designation: 'Product Manager',
      department: 'Product',
      dateOfJoining: DateTime(2019, 6, 17),
      status: EmployeeStatus.active,
    );

    test('createEmployee POSTs the input as JSON and parses data', () async {
      late http.Request captured;
      final repository = _repository((request) async {
        captured = request;
        return http.Response(_createdBody, 201);
      });

      final employee = await repository.createEmployee(input);

      expect(captured.method, 'POST');
      expect(captured.url, Uri.parse('$_baseUrl/employees'));
      expect(captured.headers['Accept'], 'application/json');
      expect(captured.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(captured.body), input.toJson());
      expect(employee.id, 30);
      expect(employee.employeeCode, 'EMP-0030');
      expect(employee.isLongServingActive, isTrue);
    });

    test('updateEmployee PUTs to <baseUrl>/employees/<id>', () async {
      late http.Request captured;
      final repository = _repository((request) async {
        captured = request;
        return http.Response(_createdBody, 200);
      });

      await repository.updateEmployee(30, input);

      expect(captured.method, 'PUT');
      expect(captured.url, Uri.parse('$_baseUrl/employees/30'));
      expect(jsonDecode(captured.body), input.toJson());
    });

    test('deleteEmployee DELETEs and accepts 204 with an empty body', () async {
      late http.Request captured;
      final repository = _repository((request) async {
        captured = request;
        return http.Response('', 204);
      });

      await repository.deleteEmployee(30);

      expect(captured.method, 'DELETE');
      expect(captured.url, Uri.parse('$_baseUrl/employees/30'));
    });

    test('422 throws ValidationException with the field errors', () {
      final repository = _repository(
        (_) async => http.Response(
          jsonEncode({
            'message': 'The email has already been taken.',
            'errors': {
              'email': ['The email has already been taken.'],
              'date_of_joining': [
                'The date of joining field must be a date before or equal to today.',
              ],
            },
          }),
          422,
        ),
      );

      expect(
        repository.createEmployee(input),
        throwsA(
          isA<ValidationException>()
              .having(
                (e) => e.message,
                'message',
                'The email has already been taken.',
              )
              .having((e) => e.fieldErrors.keys, 'fields', [
                'email',
                'date_of_joining',
              ])
              .having((e) => e.fieldErrors['email'], 'email', [
                'The email has already been taken.',
              ]),
        ),
      );
    });

    test('a 422 without usable errors still throws ValidationException', () {
      final repository = _repository((_) async => http.Response('oops', 422));

      expect(
        repository.updateEmployee(1, input),
        throwsA(
          isA<ValidationException>()
              .having((e) => e.fieldErrors, 'fieldErrors', isEmpty)
              .having(
                (e) => e.message,
                'message',
                'Please check the highlighted fields.',
              ),
        ),
      );
    });

    test('404 throws ApiException with the server message', () {
      final repository = _repository(
        (_) async =>
            http.Response(jsonEncode({'message': 'Employee not found.'}), 404),
      );

      expect(
        repository.deleteEmployee(999),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.message, 'message', 'Employee not found.'),
        ),
      );
    });

    test('ClientException on a write throws NetworkException', () {
      final repository = _repository(
        (_) async => throw http.ClientException('Connection refused'),
      );

      expect(
        repository.createEmployee(input),
        throwsA(isA<NetworkException>()),
      );
    });

    test('a 201 that does not follow the contract throws ApiException', () {
      final repository = _repository(
        (_) async => http.Response(jsonEncode({'id': 30}), 201),
      );

      expect(
        repository.createEmployee(input),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            startsWith('Unexpected response from the server'),
          ),
        ),
      );
    });
  });

  test('JSON that does not follow the contract throws ApiException', () {
    for (final body in [
      '[]',
      '{"data": "oops"}',
      _fixtureBody().replaceFirst('"status": "inactive"', '"status": "gone"'),
    ]) {
      final repository = _repository((_) async => http.Response(body, 200));
      expect(
        repository.fetchEmployees(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            startsWith('Unexpected response from the server'),
          ),
        ),
      );
    }
  });
}
