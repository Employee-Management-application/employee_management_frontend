import '../../../domain/models/employee_list.dart';

/// What the employee list screen shows. Sealed, so a `switch` over it must
/// handle every case or the code does not compile.
sealed class EmployeeListState {
  const EmployeeListState();
}

/// First load in progress; nothing to show yet.
final class EmployeeListLoading extends EmployeeListState {
  const EmployeeListLoading();
}

/// Data is on screen. A refresh keeps this state while it fetches.
final class EmployeeListLoaded extends EmployeeListState {
  const EmployeeListLoaded(this.data);

  final EmployeeList data;
}

/// The first load (or a retry) failed; [message] is shown with a Retry button.
final class EmployeeListError extends EmployeeListState {
  const EmployeeListError(this.message);

  final String message;
}
