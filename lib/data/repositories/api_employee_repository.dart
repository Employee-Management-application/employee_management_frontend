import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/employee.dart';
import '../../domain/models/employee_input.dart';
import '../../domain/models/employee_list.dart';
import '../../domain/models/json_fields.dart';
import '../exceptions.dart';
import 'employee_repository.dart';

/// Calls the employees API under [baseUrl].
class ApiEmployeeRepository implements EmployeeRepository {
  ApiEmployeeRepository(
    this._client,
    this.baseUrl, {
    this.timeout = const Duration(seconds: 10),
  });

  final http.Client _client;

  /// Base URL without a trailing slash, e.g. `http://localhost:8000/api`.
  final String baseUrl;
  final Duration timeout;

  static const _readHeaders = {'Accept': 'application/json'};
  static const _writeHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  Uri get _collection => Uri.parse('$baseUrl/employees');
  Uri _member(int id) => Uri.parse('$baseUrl/employees/$id');

  @override
  Future<EmployeeList> fetchEmployees() async {
    final response = await _send(
      () => _client.get(_collection, headers: _readHeaders),
    );
    return _parse(response, EmployeeList.fromJson);
  }

  @override
  Future<Employee> createEmployee(EmployeeInput input) async {
    final response = await _send(
      () => _client.post(
        _collection,
        headers: _writeHeaders,
        body: jsonEncode(input.toJson()),
      ),
    );
    return _parse(
      response,
      (body) => Employee.fromJson(readObject(body, 'data')),
    );
  }

  @override
  Future<Employee> updateEmployee(int id, EmployeeInput input) async {
    final response = await _send(
      () => _client.put(
        _member(id),
        headers: _writeHeaders,
        body: jsonEncode(input.toJson()),
      ),
    );
    return _parse(
      response,
      (body) => Employee.fromJson(readObject(body, 'data')),
    );
  }

  @override
  Future<void> deleteEmployee(int id) async {
    final response = await _send(
      () => _client.delete(_member(id), headers: _readHeaders),
    );
    _throwIfError(response); // 204 No Content: nothing to parse.
  }

  /// Runs [request] with the timeout and maps "could not reach the server"
  /// failures to [NetworkException].
  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(timeout);
      // ClientException covers socket errors on mobile and desktop and
      // XMLHttpRequest/CORS failures on web, without importing dart:io.
    } on http.ClientException {
      throw _unreachable();
    } on TimeoutException {
      throw _unreachable();
    }
  }

  /// Checks the status, then decodes the JSON object body with [fromJson].
  /// A body that does not follow the contract becomes an [ApiException].
  T _parse<T>(
    http.Response response,
    T Function(Map<String, dynamic> body) fromJson,
  ) {
    _throwIfError(response);
    try {
      final body = _decode(response);
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Body is not a JSON object');
      }
      return fromJson(body);
    } on FormatException catch (e) {
      throw ApiException(
        response.statusCode,
        'Unexpected response from the server: ${e.message}',
      );
    }
  }

  void _throwIfError(http.Response response) {
    final status = response.statusCode;
    if (status >= 200 && status < 300) return;
    if (status == 422) throw _validationError(response);
    throw ApiException(status, _errorMessage(response));
  }

  NetworkException _unreachable() => NetworkException(
    "Can't reach the server at $baseUrl. Is the backend running?",
  );

  /// `{"message": "...", "errors": {"<field>": ["<message>", ...]}}`.
  /// Anything malformed in `errors` is skipped rather than failing.
  ValidationException _validationError(http.Response response) {
    final fieldErrors = <String, List<String>>{};
    try {
      final body = _decode(response);
      final errors = body is Map<String, dynamic> ? body['errors'] : null;
      if (errors is Map<String, dynamic>) {
        for (final MapEntry(:key, :value) in errors.entries) {
          final messages = value is List
              ? value.whereType<String>().toList()
              : <String>[];
          if (messages.isNotEmpty) fieldErrors[key] = messages;
        }
      }
    } on FormatException {
      // Not JSON; keep the generic message below.
    }
    return ValidationException(
      _errorMessage(response, fallback: 'Please check the highlighted fields.'),
      fieldErrors,
    );
  }

  /// The contract's `{"message": "<text>"}` when present, else a generic text.
  String _errorMessage(http.Response response, {String? fallback}) {
    try {
      final body = _decode(response);
      if (body is Map<String, dynamic>) {
        final message = body['message'];
        if (message is String && message.trim().isNotEmpty) return message;
      }
    } on FormatException {
      // Not JSON; fall through to the generic message.
    }
    return fallback ??
        'The server returned an error (HTTP ${response.statusCode}).';
  }

  /// UTF-8 even when the server sends no charset (`Response.body` would fall back to Latin-1).
  Object? _decode(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes));
}
