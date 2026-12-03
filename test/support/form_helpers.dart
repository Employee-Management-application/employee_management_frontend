import 'package:employee_management/ui/employees/views/employee_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Finds a form field by its JSON name, e.g. `email`.
Finder formField(String name) => find.byKey(EmployeeFormScreen.fieldKey(name));

/// Fills every text field of the employee form.
Future<void> fillEmployeeForm(
  WidgetTester tester, {
  String firstName = 'Anita',
  String lastName = 'Desai',
  String email = 'anita.desai@example.com',
  String designation = 'Product Manager',
  String department = 'Product',
}) async {
  await tester.enterText(formField('first_name'), firstName);
  await tester.enterText(formField('last_name'), lastName);
  await tester.enterText(formField('email'), email);
  await tester.enterText(formField('designation'), designation);
  await tester.enterText(formField('department'), department);
  await tester.pump();
}

/// Opens the date picker, switches it to text input and enters [usDate]
/// (`MM/DD/YYYY`, the test locale's format).
Future<void> pickJoiningDate(WidgetTester tester, String usDate) async {
  await tester.ensureVisible(formField('date_of_joining'));
  await tester.tap(formField('date_of_joining'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Switch to input'));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    ),
    usDate,
  );
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// Taps Save (scrolling to it first) and lets the save finish.
Future<void> tapSave(WidgetTester tester) async {
  await tester.ensureVisible(formField('save'));
  await tester.tap(formField('save'));
  await tester.pumpAndSettle();
}
