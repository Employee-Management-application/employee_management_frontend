# CLAUDE.md: employee_management_frontend

## Project

A Flutter web app for managing employees. It lists every employee from the Employee Management API and **highlights in green the employees who are active and have more than 5 years of service**. Employees can also be added, edited and deleted.

- **This repo is the frontend only.** The Laravel API is a separate repository, [`employee_management_backend`](https://github.com/Employee-Management-application/employee_management_backend). Do not add PHP, start or edit the backend, or turn this into a monorepo.
- **Stack:** Flutter 3.47 (stable), Dart 3.13. Runtime packages: `http` and `intl` only. Target: web (Chrome) only.
- **Architecture:** MVVM (Model–View–ViewModel), laid out as in Flutter's architecture guide. State is `ChangeNotifier` view models with `ListenableBuilder` views and sealed state classes.
- **Configuration** is compile-time, read in `lib/config/app_config.dart`:
  - `API_BASE_URL` defaults to `http://localhost:8000/api`;
  - `USE_FAKE_API=true` serves `assets/fixtures/employees.json` instead of calling the API.

### API used by the app (shared with the backend)

| Method and path | Success |
|---|---|
| `GET /employees` | `200`: `{"data": [Employee, ...], "meta": {...}}`, longest-serving first |
| `GET /employees/{id}` | `200`: `{"data": Employee}` |
| `POST /employees` | `201`: `{"data": Employee}` |
| `PUT /employees/{id}` | `200`: `{"data": Employee}` |
| `DELETE /employees/{id}` | `204`, empty body |

- **Employee:** `id`, `employee_code` (`EMP-0001`), `first_name`, `last_name`, `full_name`, `email`, `designation`, `department`, `date_of_joining` (`YYYY-MM-DD`), `status` (`active` or `inactive`), `years_of_service`, `is_long_serving_active`.
- **meta:** `total`, `active_count`, `long_serving_active_count`, `long_service_threshold_years`, `as_of` (`YYYY-MM-DD`).
- **POST and PUT body:** all seven editable fields are required:
  - `first_name`, `last_name`, `designation`, `department`: 1–100 characters;
  - `email`: at most 191 characters, unique;
  - `date_of_joining`: not after today;
  - `status`: `active` or `inactive`.

  The server works out everything else.
- **Errors:** `{"message": "..."}`. A `422` adds `"errors": {"<field>": ["..."]}`, and an unknown id gives `404`.

## Repo structure

```
lib/
  main.dart                                     # wiring: AppConfig → repository → EmployeeListViewModel → App
  app.dart                                      # MaterialApp, theme
  config/app_config.dart                        # API_BASE_URL / USE_FAKE_API
  domain/models/                                # Model: data classes
    employee.dart                               #   Employee, EmployeeStatus (strict fromJson)
    employee_input.dart                         #   the seven editable fields sent with POST / PUT
    employee_list.dart                          #   EmployeeList, EmployeeListMeta
    json_fields.dart                            #   strict JSON field readers
  data/                                         # Model: where the data comes from
    exceptions.dart                             #   ApiException, ValidationException (422), NetworkException
    repositories/employee_repository.dart       #   abstract EmployeeRepository: list, create, update, delete
    repositories/api_employee_repository.dart   #   HTTP implementation (10 s timeout)
    repositories/fake_employee_repository.dart  #   serves the fixture; keeps changes in memory
  ui/core/themes/                               # shared look
    app_colors.dart                             #   the highlight colours (single place)
    app_theme.dart                              #   Material 3, seeded from indigo
  ui/employees/view_models/                     # ViewModel
    employee_list_view_model.dart               #   load / refresh, departments, creates the form's view model
    employee_list_state.dart                    #   sealed Loading / Loaded / Error
    employee_form_view_model.dart               #   field values, validation, save / delete, server field errors
  ui/employees/views/                           # View
    employee_list_screen.dart                   #   list, Add employee button, row tap → edit
    employee_form_screen.dart                   #   add/edit form, delete confirmation
    widgets/employee_tile.dart                  #   row, badge, years label
    widgets/summary_header.dart                 #   counts and legend
    widgets/status_chip.dart                    #   Active / Inactive chip
assets/fixtures/employees.json                  # API-shaped fixture (12 employees, 5 highlighted)
test/                                           # mirrors lib/; architecture_test.dart checks the MVVM import rules
web/                                            # web entry point and manifest
```

## Rules

- **The API above is shared with the backend repo.** Never change it without asking the user.
- **The green highlight comes from `is_long_serving_active` and nothing else.**
  - Never recompute it from dates, status or `years_of_service`, not even after an edit. Reload the list from the API instead.
  - The only exception is `FakeEmployeeRepository`, which simulates the server's rule for fake mode.
  - The highlight colours live only in `lib/ui/core/themes/app_colors.dart`. Nothing else in the UI is green.
- **MVVM layers:**
  - **Model** (`lib/domain/models/`, `lib/data/`) knows nothing about the UI.
  - **ViewModels** (`lib/ui/<feature>/view_models/`) are plain Dart. From Flutter they import only `package:flutter/foundation.dart`: no widgets, no `BuildContext`, no navigation. They hold the screen's state, validate input and call the repository.
  - **Views** (`lib/ui/<feature>/views/`) render view-model state and pass every user action to a view-model method. They never validate input, build messages from data or touch a repository.
  - Dependencies go through constructors. `main.dart` is the only place that picks the real or the fake repository. The list view model creates the form's view model.
  - `test/architecture_test.dart` enforces these imports. Keep it passing.
- **Packages:** no state-management packages, no code generation, and no runtime packages besides `http` and `intl`.
- **Platforms:** web is the only target. Do not add Android, iOS or desktop platform folders.
- **Parsing is strict:** a missing field or an unknown `status` throws `FormatException`, so an API mismatch shows up immediately.
- **Without the backend:** develop with `flutter run -d chrome --dart-define=USE_FAKE_API=true`.
- **Before finishing a change:** run `dart format .`, then `flutter analyze` (no issues) and `flutter test` (all passing). Add or update tests for every behaviour change.
