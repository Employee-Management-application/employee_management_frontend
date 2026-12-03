import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'app.dart';
import 'config/app_config.dart';
import 'data/repositories/api_employee_repository.dart';
import 'data/repositories/employee_repository.dart';
import 'data/repositories/fake_employee_repository.dart';
import 'ui/employees/view_models/employee_list_view_model.dart';

/// Start-up: AppConfig → repository → view model → App.
void main() {
  final EmployeeRepository repository = AppConfig.useFakeApi
      ? FakeEmployeeRepository()
      : ApiEmployeeRepository(http.Client(), AppConfig.apiBaseUrl);

  runApp(App(viewModel: EmployeeListViewModel(repository)));
}
