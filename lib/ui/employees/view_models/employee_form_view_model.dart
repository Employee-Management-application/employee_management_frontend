import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../data/exceptions.dart';
import '../../../data/repositories/employee_repository.dart';
import '../../../domain/models/employee.dart';
import '../../../domain/models/employee_input.dart';

/// The fields of the employee form, in screen order.
enum EmployeeFormField {
  firstName('first_name', 'First name', 100),
  lastName('last_name', 'Last name', 100),
  email('email', 'Email', 191),
  designation('designation', 'Designation', 100),
  department('department', 'Department', 100),
  dateOfJoining('date_of_joining', 'Date of joining'),
  status('status', 'Status');

  const EmployeeFormField(this.apiName, this.label, [this.maxLength]);

  /// The JSON key in the API. Server validation errors use it too.
  final String apiName;

  final String label;

  /// The longest text allowed after trimming. Only the typed fields have one.
  final int? maxLength;

  static EmployeeFormField? fromApiName(String name) {
    for (final field in values) {
      if (field.apiName == name) return field;
    }
    return null;
  }
}

/// What happened in the form. The list screen turns it into a reload and a
/// SnackBar.
enum EmployeeFormOutcome { added, updated, deleted, gone }

class EmployeeFormResult {
  const EmployeeFormResult(this.outcome, this.fullName);

  final EmployeeFormOutcome outcome;
  final String fullName;

  String get message => switch (outcome) {
    EmployeeFormOutcome.added => '$fullName added',
    EmployeeFormOutcome.updated => '$fullName updated',
    EmployeeFormOutcome.deleted => '$fullName deleted',
    EmployeeFormOutcome.gone => EmployeeFormViewModel.goneMessage,
  };
}

/// ViewModel for `EmployeeFormScreen`: adds, edits or deletes one employee.
///
/// It holds every value the form shows, checks them before anything is
/// sent, and turns the repository's answer into an [EmployeeFormResult] or
/// field errors. The server is authoritative: its `422` messages end up in
/// [errorFor], in the same place as the client-side checks. It never
/// calculates the green highlight; the list reloads from the server instead.
class EmployeeFormViewModel extends ChangeNotifier {
  EmployeeFormViewModel(
    this._repository, {
    this.employee,
    List<String> departmentSuggestions = const [],
    DateTime? today,
  }) : departmentSuggestions = List.unmodifiable(departmentSuggestions),
       today = _dateOnly(today ?? DateTime.now()),
       _text = {
         EmployeeFormField.firstName: employee?.firstName ?? '',
         EmployeeFormField.lastName: employee?.lastName ?? '',
         EmployeeFormField.email: employee?.email ?? '',
         EmployeeFormField.designation: employee?.designation ?? '',
         EmployeeFormField.department: employee?.department ?? '',
       },
       _dateOfJoining = employee?.dateOfJoining,
       _status = employee?.status ?? EmployeeStatus.active;

  static const genericErrorMessage = 'Something went wrong. Please try again.';
  static const goneMessage = 'This employee no longer exists.';

  static final _firstPickableDate = DateTime(1950);
  static final _displayDate = DateFormat('d MMM yyyy');
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final EmployeeRepository _repository;

  /// The employee being edited, or `null` when adding a new one.
  final Employee? employee;

  /// Departments already in use, offered while typing (free text allowed).
  final List<String> departmentSuggestions;

  /// The last date the date picker allows. The device's today unless
  /// a test passes a fixed date.
  final DateTime today;

  bool get isEditing => employee != null;

  String get title => isEditing ? 'Edit employee' : 'Add employee';

  String get saveLabel => isEditing ? 'Save changes' : 'Add employee';

  /// Shown read-only at the top of the edit form.
  String? get employeeCode => employee?.employeeCode;

  // Values ------------------------------------------------------------------

  final Map<EmployeeFormField, String> _text;

  /// The current text of a typed field, as the user entered it.
  String text(EmployeeFormField field) => _text[field] ?? '';

  /// Stores what the user typed. Notifies only when this removes an error:
  /// the text field already shows the text itself.
  void setText(EmployeeFormField field, String value) {
    _text[field] = value;
    _clearError(field);
  }

  DateTime? _dateOfJoining;

  DateTime? get dateOfJoining => _dateOfJoining;

  /// `d MMM yyyy`, or empty before a date is picked.
  String get dateOfJoiningText {
    final date = _dateOfJoining;
    return date == null ? '' : _displayDate.format(date);
  }

  void setDateOfJoining(DateTime date) {
    _dateOfJoining = _dateOnly(date);
    _fieldErrors = _without(EmployeeFormField.dateOfJoining);
    _notify();
  }

  /// Where the date picker opens: the current date, but never after [today].
  DateTime get initialPickerDate {
    final current = _dateOfJoining;
    return current == null || current.isAfter(today) ? today : current;
  }

  /// The first date the picker allows: 1950, or earlier if the employee
  /// already has an earlier date.
  DateTime get firstPickerDate {
    final initial = initialPickerDate;
    return initial.isBefore(_firstPickableDate) ? initial : _firstPickableDate;
  }

  EmployeeStatus _status;

  EmployeeStatus get status => _status;

  void setStatus(EmployeeStatus status) {
    _status = status;
    _fieldErrors = _without(EmployeeFormField.status);
    _notify();
  }

  /// Suggestions for the department field: every known department that
  /// contains [query], ignoring case, except an exact match.
  Iterable<String> departmentOptions(String query) {
    final typed = query.trim().toLowerCase();
    return departmentSuggestions.where((department) {
      final option = department.toLowerCase();
      return option.contains(typed) && option != typed;
    });
  }

  // State -------------------------------------------------------------------

  bool _isSaving = false;

  /// A save or delete is in progress; the form disables its buttons.
  bool get isSaving => _isSaving;

  Map<EmployeeFormField, String> _fieldErrors = const {};

  /// One message per field, from the client-side checks or from the server.
  Map<EmployeeFormField, String> get fieldErrors => _fieldErrors;

  String? errorFor(EmployeeFormField field) => _fieldErrors[field];

  String? _generalError;
  bool _employeeGone = false;
  bool _disposed = false;

  /// Returns the last error that does not belong to a field once, then
  /// `null`, so the screen shows it in a single SnackBar.
  String? takeGeneralError() {
    final error = _generalError;
    _generalError = null;
    return error;
  }

  String get deleteTitle => 'Delete ${employee?.fullName}?';

  String get deleteMessage =>
      'This permanently removes ${employee?.fullName} '
      "(${employee?.employeeCode}). This can't be undone.";

  // Commands ----------------------------------------------------------------

  /// Checks the input, then creates or updates the employee.
  ///
  /// Returns what happened, for the screen to close with. Returns `null`
  /// when the form stays open: see [errorFor] and [takeGeneralError].
  Future<EmployeeFormResult?> save() async {
    if (_isSaving) return null;
    final errors = _validate();
    if (errors.isNotEmpty) {
      _fieldErrors = Map.unmodifiable(errors);
      _notify();
      return null;
    }
    final input = _input();
    final employee = this.employee;
    final saved = await _run(
      () => employee == null
          ? _repository.createEmployee(input)
          : _repository.updateEmployee(employee.id, input),
    );
    if (saved == null) return _goneResult();
    return EmployeeFormResult(
      isEditing ? EmployeeFormOutcome.updated : EmployeeFormOutcome.added,
      saved.fullName,
    );
  }

  /// Deletes the employee being edited. Returns what happened, or `null`
  /// when the form stays open.
  Future<EmployeeFormResult?> delete() async {
    final employee = this.employee;
    if (employee == null || _isSaving) return null;
    final deleted = await _run(() async {
      await _repository.deleteEmployee(employee.id);
      return true;
    });
    if (deleted == null) return _goneResult();
    return EmployeeFormResult(EmployeeFormOutcome.deleted, employee.fullName);
  }

  // Internals ---------------------------------------------------------------

  /// The client-side checks mirror the API's rules; the server checks again.
  Map<EmployeeFormField, String> _validate() => {
    for (final field in EmployeeFormField.values) field: ?_check(field),
  };

  String? _check(EmployeeFormField field) => switch (field) {
    EmployeeFormField.dateOfJoining =>
      _dateOfJoining == null ? '${field.label} is required.' : null,
    EmployeeFormField.status => null,
    _ => _checkText(field, text(field).trim()),
  };

  static String? _checkText(EmployeeFormField field, String value) {
    if (value.isEmpty) return '${field.label} is required.';
    if (field == EmployeeFormField.email && !_emailPattern.hasMatch(value)) {
      return 'Enter a valid email address.';
    }
    final max = field.maxLength;
    if (max != null && value.length > max) {
      return '${field.label} must be at most $max characters.';
    }
    return null;
  }

  EmployeeInput _input() => EmployeeInput(
    firstName: text(EmployeeFormField.firstName).trim(),
    lastName: text(EmployeeFormField.lastName).trim(),
    email: text(EmployeeFormField.email).trim(),
    designation: text(EmployeeFormField.designation).trim(),
    department: text(EmployeeFormField.department).trim(),
    dateOfJoining: _dateOfJoining!,
    status: _status,
  );

  /// Runs one repository call and turns its failure into state. Returns
  /// `null` when it failed.
  Future<T?> _run<T>(Future<T> Function() action) async {
    _isSaving = true;
    _fieldErrors = const {};
    _employeeGone = false;
    _notify();
    try {
      return await action();
    } on ValidationException catch (e) {
      _applyValidationErrors(e);
    } on ApiException catch (e) {
      if (e.statusCode == 404 && isEditing) {
        _employeeGone = true;
      } else {
        _generalError = e.message;
      }
    } on RepositoryException catch (e) {
      _generalError = e.message;
    } catch (e) {
      debugPrint('Unexpected error while saving an employee: $e');
      _generalError = genericErrorMessage;
    } finally {
      _isSaving = false;
      _notify();
    }
    return null;
  }

  /// A `404` on update or delete: someone else already deleted this
  /// employee, so the form closes and the list reloads.
  EmployeeFormResult? _goneResult() => _employeeGone
      ? EmployeeFormResult(EmployeeFormOutcome.gone, employee?.fullName ?? '')
      : null;

  /// Field messages go under their fields; anything else (or a `422` with
  /// no field messages at all) goes to the SnackBar.
  void _applyValidationErrors(ValidationException e) {
    final known = <EmployeeFormField, String>{};
    final other = <String>[];
    for (final MapEntry(:key, :value) in e.fieldErrors.entries) {
      final field = EmployeeFormField.fromApiName(key);
      if (field != null) {
        known[field] = value.first;
      } else {
        other.add(value.first);
      }
    }
    _fieldErrors = Map.unmodifiable(known);
    if (other.isNotEmpty) {
      _generalError = other.join(' ');
    } else if (known.isEmpty) {
      _generalError = e.message;
    }
  }

  void _clearError(EmployeeFormField field) {
    if (!_fieldErrors.containsKey(field)) return;
    _fieldErrors = _without(field);
    _notify();
  }

  Map<EmployeeFormField, String> _without(EmployeeFormField field) =>
      _fieldErrors.containsKey(field)
      ? Map.unmodifiable({..._fieldErrors}..remove(field))
      : _fieldErrors;

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  void _notify() {
    // A request can finish after the form (and this view model) is gone.
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
