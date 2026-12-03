import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/employee.dart';
import '../../../domain/models/employee_list.dart';
import '../view_models/employee_form_view_model.dart';
import '../view_models/employee_list_state.dart';
import '../view_models/employee_list_view_model.dart';
import 'employee_form_screen.dart';
import 'widgets/employee_tile.dart';
import 'widgets/summary_header.dart';

/// Summary, legend and the employee list. The FAB adds an employee and
/// tapping a row edits one. The View in MVVM: it shows
/// [EmployeeListScreen.viewModel]'s state and passes actions to it.
class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({super.key, required this.viewModel});

  final EmployeeListViewModel viewModel;

  /// On wide screens the list is centred at this width.
  static const maxContentWidth = 960.0;

  @override
  State<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends State<EmployeeListScreen> {
  final _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_showRefreshError);
    widget.viewModel.load();
  }

  @override
  void didUpdateWidget(EmployeeListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_showRefreshError);
      widget.viewModel.addListener(_showRefreshError);
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_showRefreshError);
    super.dispose();
  }

  /// A failed refresh keeps the list on screen and reports the error here.
  void _showRefreshError() {
    final error = widget.viewModel.takeRefreshError();
    if (error == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text("Couldn't refresh. $error")));
  }

  /// AppBar refresh: with data on screen, show the pull-to-refresh spinner
  /// (it calls `viewModel.refresh()`); after an error, load again.
  Future<void> _onRefreshPressed() async {
    switch (widget.viewModel.state) {
      case EmployeeListLoaded():
        await _refreshIndicatorKey.currentState?.show();
      case EmployeeListError():
        await widget.viewModel.load();
      case EmployeeListLoading():
        return;
    }
  }

  /// Opens the form to add ([employee] is `null`) or edit. After a save or
  /// delete, confirms it and reloads the list, so the highlight and the
  /// counts come from the server.
  Future<void> _openForm([Employee? employee]) async {
    // Created once, outside the route builder, which may run more than once.
    final formViewModel = widget.viewModel.formViewModel(employee: employee);
    final result = await Navigator.of(context).push<EmployeeFormResult>(
      MaterialPageRoute(
        builder: (_) => EmployeeFormScreen(viewModel: formViewModel),
      ),
    );
    if (result == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(result.message)));
    await widget.viewModel.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final state = widget.viewModel.state;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Employees'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh',
                onPressed: state is EmployeeListLoading
                    ? null
                    : _onRefreshPressed,
              ),
            ],
          ),
          body: switch (state) {
            EmployeeListLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            EmployeeListError(:final message) => _ErrorView(
              message: message,
              onRetry: widget.viewModel.load,
            ),
            EmployeeListLoaded(:final data) => RefreshIndicator(
              key: _refreshIndicatorKey,
              onRefresh: widget.viewModel.refresh,
              child: data.employees.isEmpty
                  ? const _EmptyView()
                  : _EmployeeListView(data: data, onEdit: _openForm),
            ),
          },
          floatingActionButton: state is EmployeeListLoaded
              ? FloatingActionButton.extended(
                  key: const ValueKey('add-employee-fab'),
                  onPressed: _openForm,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Add employee'),
                )
              : null,
        );
      },
    );
  }
}

class _EmployeeListView extends StatelessWidget {
  const _EmployeeListView({required this.data, required this.onEdit});

  final EmployeeList data;
  final void Function(Employee employee) onEdit;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.max(
          12.0,
          (constraints.maxWidth - EmployeeListScreen.maxContentWidth) / 2,
        );
        final employees = data.employees;
        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          // Bottom padding keeps the last row clear of the "Add employee" FAB.
          padding: EdgeInsets.fromLTRB(side, 0, side, 96),
          itemCount: employees.length + 1,
          // Rendered in API order; never re-sorted.
          itemBuilder: (context, index) {
            if (index == 0) return SummaryHeader(meta: data.meta);
            final employee = employees[index - 1];
            return EmployeeTile(
              employee: employee,
              onTap: () => onEdit(employee),
            );
          },
        );
      },
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    // Scrollable so pull-to-refresh still works with nothing to show.
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: constraints.maxHeight,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 48,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No employees found.',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 48, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text(
                "Couldn't load employees",
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
