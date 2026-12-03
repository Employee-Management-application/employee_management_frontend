import 'package:flutter/material.dart';

import '../../../domain/models/employee.dart';
import '../view_models/employee_form_view_model.dart';

/// Add or edit one employee, and delete it in edit mode.
///
/// The View in MVVM: it shows what [viewModel] holds and passes every change
/// and button press to it. Pops with an [EmployeeFormResult] after a
/// successful save or delete, and with `null` when cancelled.
class EmployeeFormScreen extends StatefulWidget {
  const EmployeeFormScreen({super.key, required this.viewModel});

  /// Created for this screen by `EmployeeListViewModel.formViewModel()`.
  /// The screen disposes it when it closes.
  final EmployeeFormViewModel viewModel;

  static const maxContentWidth = 600.0;

  /// Keys tests use to find the fields, e.g. `employee-form-email`.
  static Key fieldKey(String name) => ValueKey('employee-form-$name');

  @override
  State<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends State<EmployeeFormScreen> {
  late final EmployeeFormViewModel _viewModel = widget.viewModel;

  /// Shows the picked date. The view model holds the date itself.
  late final _dateText = TextEditingController(
    text: _viewModel.dateOfJoiningText,
  );

  @override
  void dispose() {
    _viewModel.dispose();
    _dateText.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final result = await _viewModel.save();
    if (mounted) _closeOrReport(result);
  }

  Future<void> _confirmDelete() async {
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_viewModel.deleteTitle),
        content: Text(_viewModel.deleteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('delete-confirm-button'),
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final result = await _viewModel.delete();
    if (mounted) _closeOrReport(result);
  }

  /// With a result, goes back to the list. Otherwise the form stays open
  /// with the input kept, and an error that belongs to no field shows in a
  /// SnackBar.
  void _closeOrReport(EmployeeFormResult? result) {
    if (result != null) {
      Navigator.of(context).pop(result);
      return;
    }
    final error = _viewModel.takeGeneralError();
    if (error == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _viewModel.initialPickerDate,
      firstDate: _viewModel.firstPickerDate,
      // A future joining date cannot be picked.
      lastDate: _viewModel.today,
      helpText: EmployeeFormField.dateOfJoining.label,
    );
    if (picked == null || !mounted) return;
    _viewModel.setDateOfJoining(picked);
    _dateText.text = _viewModel.dateOfJoiningText;
  }

  static InputDecoration _decoration(String label, {Widget? suffixIcon}) =>
      InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        suffixIcon: suffixIcon,
      );

  Widget _textField(
    EmployeeFormField field, {
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.words,
  }) {
    return TextFormField(
      key: EmployeeFormScreen.fieldKey(field.apiName),
      initialValue: _viewModel.text(field),
      decoration: _decoration(field.label),
      keyboardType: keyboardType,
      textCapitalization: capitalization,
      textInputAction: TextInputAction.next,
      forceErrorText: _viewModel.errorFor(field),
      onChanged: (value) => _viewModel.setText(field, value),
    );
  }

  Widget _departmentField() {
    const field = EmployeeFormField.department;
    return Autocomplete<String>(
      initialValue: TextEditingValue(text: _viewModel.text(field)),
      optionsBuilder: (value) => _viewModel.departmentOptions(value.text),
      onSelected: (value) => _viewModel.setText(field, value),
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        return TextFormField(
          key: EmployeeFormScreen.fieldKey(field.apiName),
          controller: controller,
          focusNode: focusNode,
          decoration: _decoration(field.label),
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          forceErrorText: _viewModel.errorFor(field),
          onChanged: (value) => _viewModel.setText(field, value),
          onFieldSubmitted: (_) => onFieldSubmitted(),
        );
      },
    );
  }

  Widget _dateField() {
    const field = EmployeeFormField.dateOfJoining;
    return TextFormField(
      key: EmployeeFormScreen.fieldKey(field.apiName),
      controller: _dateText,
      readOnly: true,
      decoration: _decoration(
        field.label,
        suffixIcon: const Icon(Icons.calendar_today_outlined),
      ),
      forceErrorText: _viewModel.errorFor(field),
      onTap: _pickDate,
    );
  }

  Widget _statusField(ThemeData theme) {
    const field = EmployeeFormField.status;
    final error = _viewModel.errorFor(field);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(field.label, style: theme.textTheme.labelLarge),
        SegmentedButton<EmployeeStatus>(
          key: EmployeeFormScreen.fieldKey(field.apiName),
          segments: const [
            ButtonSegment(
              value: EmployeeStatus.active,
              label: Text('Active'),
              icon: Icon(Icons.check_circle_outline),
            ),
            ButtonSegment(
              value: EmployeeStatus.inactive,
              label: Text('Inactive'),
              icon: Icon(Icons.pause_circle_outline),
            ),
          ],
          selected: {_viewModel.status},
          onSelectionChanged: (selection) =>
              _viewModel.setStatus(selection.first),
        ),
        if (error != null)
          Text(
            error,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final saving = _viewModel.isSaving;
        final employeeCode = _viewModel.employeeCode;
        return Scaffold(
          appBar: AppBar(
            title: Text(_viewModel.title),
            actions: [
              if (_viewModel.isEditing)
                IconButton(
                  key: EmployeeFormScreen.fieldKey('delete'),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Delete employee',
                  onPressed: saving ? null : _confirmDelete,
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: EmployeeFormScreen.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    if (employeeCode != null)
                      Text.rich(
                        TextSpan(
                          text: 'Employee code ',
                          children: [
                            TextSpan(
                              text: employeeCode,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    _textField(EmployeeFormField.firstName),
                    _textField(EmployeeFormField.lastName),
                    _textField(
                      EmployeeFormField.email,
                      keyboardType: TextInputType.emailAddress,
                      capitalization: TextCapitalization.none,
                    ),
                    _textField(EmployeeFormField.designation),
                    _departmentField(),
                    _dateField(),
                    _statusField(theme),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: saving
                              ? null
                              : () => Navigator.of(context).maybePop(),
                          child: const Text('Cancel'),
                        ),
                        FilledButton.icon(
                          key: EmployeeFormScreen.fieldKey('save'),
                          onPressed: saving ? null : _save,
                          icon: saving
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.check),
                          label: Text(_viewModel.saveLabel),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
