import '../../domain/models/employee.dart';
import '../../domain/models/employee_input.dart';
import '../../domain/models/employee_list.dart';

/// Reads and changes employees.
///
/// Implementations throw a `RepositoryException` (see `exceptions.dart`) when
/// a call fails: `ValidationException` for invalid input (422),
/// `ApiException` for any other error status (404 included) and
/// `NetworkException` when the server cannot be reached.
abstract class EmployeeRepository {
  Future<EmployeeList> fetchEmployees();

  /// Returns the new employee as the server stored it (id, code, highlight).
  Future<Employee> createEmployee(EmployeeInput input);

  /// Replaces all editable fields; returns the employee with recomputed
  /// `yearsOfService` and `isLongServingActive`.
  Future<Employee> updateEmployee(int id, EmployeeInput input);

  Future<void> deleteEmployee(int id);
}
