import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/employee.dart';
import '../../../core/themes/app_colors.dart';
import 'status_chip.dart';

/// `< 1 yr` for 0, `1 yr` for 1, `N yrs` otherwise.
String yearsOfServiceLabel(int years) => switch (years) {
  0 => '< 1 yr',
  1 => '1 yr',
  _ => '$years yrs',
};

/// One employee row. Highlighted in green if and only if
/// [Employee.isLongServingActive] is true; status, dates and years of service
/// are never used to decide it.
class EmployeeTile extends StatelessWidget {
  const EmployeeTile({super.key, required this.employee, this.onTap});

  final Employee employee;

  /// Opens the edit form. Without it the row is not interactive.
  final VoidCallback? onTap;

  /// Below this content width the chips move under the text.
  static const _inlineTagsMinWidth = 440.0;

  static final _dateFormat = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final highlighted = employee.isLongServingActive;
    final textTheme = Theme.of(context).textTheme;
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    final joined = _dateFormat.format(employee.dateOfJoining);
    final tags = <Widget>[
      StatusChip(status: employee.status),
      if (highlighted) LongServiceBadge(employeeId: employee.id),
    ];

    return Card(
      key: ValueKey('employee-tile-${employee.id}'),
      color: highlighted ? AppColors.highlightBackground : null,
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        container: true,
        excludeSemantics: true,
        label: _semanticsLabel(joined),
        button: onTap != null,
        onTap: onTap,
        onTapHint: onTap != null ? 'Edit' : null,
        child: InkWell(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  width: 4,
                  color: highlighted
                      ? AppColors.highlightAccent
                      : Colors.transparent,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final inlineTags =
                      constraints.maxWidth >= _inlineTagsMinWidth;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InitialsAvatar(employee: employee),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              spacing: 8,
                              children: [
                                Expanded(
                                  child: Text(
                                    employee.fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (inlineTags) ...tags,
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${employee.designation} · ${employee.department}',
                              style: textTheme.bodyMedium?.copyWith(
                                color: secondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${employee.employeeCode} · Joined $joined · '
                              '${yearsOfServiceLabel(employee.yearsOfService)}',
                              style: textTheme.bodySmall?.copyWith(
                                color: secondary,
                              ),
                            ),
                            if (!inlineTags) ...[
                              const SizedBox(height: 8),
                              Wrap(spacing: 8, runSpacing: 4, children: tags),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The whole row as one screen-reader announcement. The highlight is
  /// spoken, not only shown in colour.
  String _semanticsLabel(String joined) {
    final years = switch (employee.yearsOfService) {
      0 => 'less than 1 year of service',
      1 => '1 year of service',
      final n => '$n years of service',
    };
    final status = switch (employee.status) {
      EmployeeStatus.active => 'Active',
      EmployeeStatus.inactive => 'Inactive',
    };
    return [
      employee.isLongServingActive
          ? '${employee.fullName}, long-serving active employee'
          : employee.fullName,
      '${employee.designation}, ${employee.department}',
      '${employee.employeeCode}, joined $joined, $years',
      'Status: $status',
    ].join('. ');
  }
}

/// Green "Long service" badge with an icon, shown on highlighted rows only.
class LongServiceBadge extends StatelessWidget {
  LongServiceBadge({required this.employeeId})
    : super(key: ValueKey('long-service-badge-$employeeId'));

  final int employeeId;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.highlightAccent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 2, 8, 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            const Icon(
              Icons.star_rounded,
              size: 16,
              color: AppColors.onHighlightAccent,
            ),
            Text(
              'Long service',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.onHighlightAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar({required this.employee});

  final Employee employee;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initials =
        '${employee.firstName.characters.take(1)}'
                '${employee.lastName.characters.take(1)}'
            .toUpperCase();
    return CircleAvatar(
      radius: 20,
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
      child: Text(initials),
    );
  }
}
