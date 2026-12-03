import 'package:flutter/material.dart';

import '../../../../domain/models/employee_list.dart';
import '../../../core/themes/app_colors.dart';

/// Counts and the highlight legend, all taken from the API's `meta`.
class SummaryHeader extends StatelessWidget {
  const SummaryHeader({super.key, required this.meta});

  final EmployeeListMeta meta;

  static String summaryText(EmployeeListMeta meta) {
    final employees = meta.total == 1 ? 'employee' : 'employees';
    return '${meta.total} $employees · ${meta.activeCount} active · '
        '${meta.longServingActiveCount} highlighted';
  }

  static String legendText(EmployeeListMeta meta) {
    final threshold = meta.longServiceThresholdYears;
    final years = threshold == 1 ? 'year' : 'years';
    return 'Highlighted: active employees with more than $threshold $years '
        'of service';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(summaryText(meta), style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                key: const ValueKey('legend-swatch'),
                width: 16,
                height: 16,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  color: AppColors.highlightAccent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(legendText(meta), style: textTheme.bodyMedium),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
