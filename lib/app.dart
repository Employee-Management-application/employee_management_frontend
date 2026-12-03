import 'package:flutter/material.dart';

import 'ui/core/themes/app_theme.dart';
import 'ui/employees/view_models/employee_list_view_model.dart';
import 'ui/employees/views/employee_list_screen.dart';

class App extends StatelessWidget {
  const App({super.key, required this.viewModel});

  final EmployeeListViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Employees',
      debugShowCheckedModeBanner: false,
      // Light only: the highlight colours are tuned for a light surface.
      theme: AppTheme.light(),
      home: EmployeeListScreen(viewModel: viewModel),
    );
  }
}
