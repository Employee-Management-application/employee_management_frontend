/// Errors an [EmployeeRepository] throws. [message] is safe to show to users.
sealed class RepositoryException implements Exception {
  const RepositoryException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The server answered, but with a non-2xx status or a body that does not
/// follow the API contract.
final class ApiException extends RepositoryException {
  const ApiException(this.statusCode, super.message);

  final int statusCode;
}

/// `422`: the server rejected the input of a create or update.
///
/// [fieldErrors] maps an API field name (e.g. `email`) to its
/// messages, the first of which is shown under that form field.
final class ValidationException extends RepositoryException {
  const ValidationException(super.message, this.fieldErrors);

  final Map<String, List<String>> fieldErrors;
}

/// The server could not be reached (connection refused, DNS, CORS, timeout).
final class NetworkException extends RepositoryException {
  const NetworkException(super.message);
}
