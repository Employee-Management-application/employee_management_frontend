import 'package:flutter/material.dart';

import '../../../../domain/models/employee.dart';

/// "Active" (outlined, primary colour) or "Inactive" (grey).
///
/// Never green, so status is not confused with the long-service highlight.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final EmployeeStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (label, foreground, background, border) = switch (status) {
      EmployeeStatus.active => (
        'Active',
        colors.primary,
        Colors.transparent,
        colors.primary,
      ),
      EmployeeStatus.inactive => (
        'Inactive',
        Colors.grey.shade800,
        Colors.grey.shade200,
        Colors.grey.shade400,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
