import 'package:flutter/foundation.dart';

import '../../../data/exceptions.dart';
import '../../../data/repositories/employee_repository.dart';
import '../../../domain/models/employee.dart';
import 'employee_form_view_model.dart';
import 'employee_list_state.dart';

/// ViewModel for `EmployeeListScreen`: loads employees from
/// an [EmployeeRepository], exposes [state], and creates the view model for
/// the add/edit form.
class EmployeeListViewModel extends ChangeNotifier {
  EmployeeListViewModel(this._repository);

  static const genericErrorMessage =
      'Something went wrong while loading employees.';

  final EmployeeRepository _repository;

  EmployeeListState _state = const EmployeeListLoading();
  EmployeeListState get state => _state;

  /// The departments in the loaded list, sorted and without duplicates.
  /// Empty until the list has loaded.
  List<String> get departments => switch (_state) {
    EmployeeListLoaded(:final data) => List.unmodifiable(
      data.employees.map((e) => e.department).toSet().toList()..sort(),
    ),
    _ => const [],
  };

  /// A new view model for the form: add mode without [employee], edit mode
  /// with one. It shares this view model's repository and suggests the
  /// current [departments]. The form screen disposes it.
  EmployeeFormViewModel formViewModel({Employee? employee}) =>
      EmployeeFormViewModel(
        _repository,
        employee: employee,
        departmentSuggestions: departments,
      );

  bool _fetching = false;
  bool _disposed = false;
  String? _refreshError;

  /// Returns the error of the last failed [refresh] once, then `null`, so the
  /// screen shows it in a single SnackBar.
  String? takeRefreshError() {
    final error = _refreshError;
    _refreshError = null;
    return error;
  }

  /// Shows the loading state, then the list or an error.
  /// Ignored while a load or refresh is already running.
  Future<void> load() async {
    if (_fetching) return;
    _fetching = true;
    _setState(const EmployeeListLoading());
    try {
      _setState(EmployeeListLoaded(await _repository.fetchEmployees()));
    } catch (error) {
      _setState(EmployeeListError(_messageFor(error)));
    } finally {
      _fetching = false;
    }
  }

  /// Fetches again while the current list stays on screen. On failure the
  /// old list is kept and the error is available from [takeRefreshError].
  /// Without a list on screen (error state) this is the same as [load].
  Future<void> refresh() async {
    final current = _state;
    if (current is! EmployeeListLoaded) return load();
    if (_fetching) return;
    _fetching = true;
    try {
      _setState(EmployeeListLoaded(await _repository.fetchEmployees()));
    } catch (error) {
      _refreshError = _messageFor(error);
      _notify();
    } finally {
      _fetching = false;
    }
  }

  String _messageFor(Object error) {
    if (error is RepositoryException) return error.message;
    debugPrint('Unexpected error while loading employees: $error');
    return genericErrorMessage;
  }

  void _setState(EmployeeListState state) {
    _state = state;
    _notify();
  }

  void _notify() {
    // A fetch can finish after the screen (and this view model) is gone.
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
