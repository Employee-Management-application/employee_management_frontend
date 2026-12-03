import 'package:employee_management/data/exceptions.dart';
import 'package:employee_management/data/repositories/fake_employee_repository.dart';
import 'package:employee_management/ui/core/themes/app_colors.dart';
import 'package:employee_management/ui/core/themes/app_theme.dart';
import 'package:employee_management/ui/employees/view_models/employee_list_view_model.dart';
import 'package:employee_management/ui/employees/views/employee_form_screen.dart';
import 'package:employee_management/ui/employees/views/employee_list_screen.dart';
import 'package:employee_management/ui/employees/views/widgets/employee_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/form_helpers.dart';
import '../../../support/test_data.dart';

/// Pumps the screen. A tall surface builds every tile of the fixture.
Future<EmployeeListViewModel> _pumpScreen(
  WidgetTester tester,
  FakeEmployeeRepository repository, {
  Size size = const Size(1280, 3000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final viewModel = EmployeeListViewModel(repository);
  addTearDown(viewModel.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: EmployeeListScreen(viewModel: viewModel),
    ),
  );
  return viewModel;
}

List<Card> _tileCards(WidgetTester tester) => tester
    .widgetList<Card>(find.byType(Card))
    .where((card) => '${card.key}'.contains('employee-tile-'))
    .toList();

void main() {
  testWidgets('shows a progress indicator during the first load', (
    tester,
  ) async {
    final repository = FakeEmployeeRepository(
      data: fixtureEmployeeList(),
      delay: const Duration(milliseconds: 400),
    );
    await _pumpScreen(tester, repository);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(EmployeeTile), findsNothing);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(EmployeeTile), findsWidgets);
  });

  testWidgets('error view shows the message and Retry loads again', (
    tester,
  ) async {
    final repository = FakeEmployeeRepository(
      data: fixtureEmployeeList(),
      delay: Duration.zero,
      error: const NetworkException(
        "Can't reach the server at http://localhost:8000/api. "
        'Is the backend running?',
      ),
    );
    await _pumpScreen(tester, repository);
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load employees"), findsOneWidget);
    expect(
      find.text(
        "Can't reach the server at http://localhost:8000/api. "
        'Is the backend running?',
      ),
      findsOneWidget,
    );
    expect(repository.fetchCount, 1);

    repository.error = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(repository.fetchCount, 2);
    expect(find.text("Couldn't load employees"), findsNothing);
    expect(find.byType(EmployeeTile), findsNWidgets(12));
  });

  testWidgets('shows the empty state', (tester) async {
    final repository = FakeEmployeeRepository(
      data: testEmployeeList([]),
      delay: Duration.zero,
    );
    await _pumpScreen(tester, repository);
    await tester.pumpAndSettle();

    expect(find.text('No employees found.'), findsOneWidget);
    expect(find.byType(EmployeeTile), findsNothing);
  });

  testWidgets('summary header and legend show the meta counts', (tester) async {
    final repository = FakeEmployeeRepository(
      data: fixtureEmployeeList(),
      delay: Duration.zero,
    );
    await _pumpScreen(tester, repository);
    await tester.pumpAndSettle();

    expect(
      find.text('12 employees · 9 active · 5 highlighted'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Highlighted: active employees with more than 5 years of service',
      ),
      findsOneWidget,
    );
    final swatch = tester.widget<Container>(
      find.byKey(const ValueKey('legend-swatch')),
    );
    expect(
      (swatch.decoration! as BoxDecoration).color,
      AppColors.highlightAccent,
    );
  });

  testWidgets(
    'with the fixture, exactly 5 tiles are highlighted, in API order',
    (tester) async {
      final repository = FakeEmployeeRepository(
        data: fixtureEmployeeList(),
        delay: Duration.zero,
      );
      await _pumpScreen(tester, repository);
      await tester.pumpAndSettle();

      final cards = _tileCards(tester);
      expect(cards, hasLength(12));
      final highlighted = cards
          .where((card) => card.color == AppColors.highlightBackground)
          .map((card) => '${card.key}')
          .toList();
      expect(highlighted, [
        "[<'employee-tile-9'>]",
        "[<'employee-tile-12'>]",
        "[<'employee-tile-2'>]",
        "[<'employee-tile-10'>]",
        "[<'employee-tile-5'>]",
      ]);
      expect(
        find.byWidgetPredicate(
          (w) => '${w.key}'.contains('long-service-badge-'),
        ),
        findsNWidgets(5),
      );
      // Not green: exactly 5 years (Sara), inactive long tenure (Meera, Arjun).
      for (final id in [3, 8, 1]) {
        expect(find.byKey(ValueKey('long-service-badge-$id')), findsNothing);
      }
      expect(
        tester
            .widgetList<EmployeeTile>(find.byType(EmployeeTile))
            .map((tile) => tile.employee.id),
        [8, 9, 12, 1, 2, 10, 5, 3, 6, 11, 4, 7],
      );
    },
  );

  testWidgets('a failed refresh keeps the list and shows a SnackBar', (
    tester,
  ) async {
    final repository = FakeEmployeeRepository(
      data: fixtureEmployeeList(),
      delay: Duration.zero,
    );
    await _pumpScreen(tester, repository);
    await tester.pumpAndSettle();

    repository.error = const ApiException(500, 'Server Error');
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();

    expect(repository.fetchCount, 2);
    expect(find.text("Couldn't refresh. Server Error"), findsOneWidget);
    expect(find.byType(EmployeeTile), findsNWidgets(12));
  });

  testWidgets('pull-to-refresh fetches again', (tester) async {
    final repository = FakeEmployeeRepository(
      data: fixtureEmployeeList(),
      delay: Duration.zero,
    );
    await _pumpScreen(tester, repository, size: const Size(1280, 800));
    await tester.pumpAndSettle();

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(repository.fetchCount, 2);
    expect(find.byType(EmployeeTile), findsWidgets);
  });

  testWidgets('the AppBar refresh button retries from the error state', (
    tester,
  ) async {
    final repository = FakeEmployeeRepository(
      data: fixtureEmployeeList(),
      delay: Duration.zero,
      error: const ApiException(500, 'Server Error'),
    );
    await _pumpScreen(tester, repository);
    await tester.pumpAndSettle();
    expect(find.text('Server Error'), findsOneWidget);

    repository.error = null;
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();

    expect(find.byType(EmployeeTile), findsNWidgets(12));
  });

  for (final width in [360.0, 1280.0, 1440.0]) {
    testWidgets('lays out without overflow at $width px', (tester) async {
      final repository = FakeEmployeeRepository(
        data: fixtureEmployeeList(),
        delay: Duration.zero,
      );
      await _pumpScreen(tester, repository, size: Size(width, 3000));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final cardWidth = tester
          .getSize(find.byKey(const ValueKey('employee-tile-9')))
          .width;
      expect(cardWidth, lessThanOrEqualTo(EmployeeListScreen.maxContentWidth));
      if (width > EmployeeListScreen.maxContentWidth) {
        // Centred: equal space on both sides.
        final left = tester
            .getTopLeft(find.byKey(const ValueKey('employee-tile-9')))
            .dx;
        expect(left, closeTo((width - cardWidth) / 2, 1));
      }
    });
  }

  group('add, edit and delete (v1.1)', () {
    Future<FakeEmployeeRepository> pumpLoaded(WidgetTester tester) async {
      final repository = FakeEmployeeRepository(
        data: fixtureEmployeeList(),
        delay: Duration.zero,
      );
      await _pumpScreen(tester, repository, size: const Size(1280, 1400));
      await tester.pumpAndSettle();
      return repository;
    }

    Finder tile(int id) => find.byKey(ValueKey('employee-tile-$id'));

    testWidgets('the Add employee button opens an empty form', (tester) async {
      await pumpLoaded(tester);

      await tester.tap(find.byKey(const ValueKey('add-employee-fab')));
      await tester.pumpAndSettle();

      expect(find.byType(EmployeeFormScreen), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Add employee'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: formField('first_name'),
                matching: find.byType(TextField),
              ),
            )
            .controller
            ?.text,
        isEmpty,
      );
    });

    testWidgets('tapping a row opens it in the edit form', (tester) async {
      await pumpLoaded(tester);

      await tester.tap(tile(2));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Edit employee'), findsOneWidget);
      expect(
        find.text('Employee code EMP-0002', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('a row is announced as a button with an Edit hint', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpLoaded(tester);

      // The row's own node (inside the Card's container), found by its label.
      final node = tester.getSemantics(
        find.bySemanticsLabel(
          RegExp(r'^Priya Sharma, long-serving active employee\.'),
        ),
      );
      expect(
        node,
        isSemantics(isButton: true, hasTapAction: true, onTapHint: 'Edit'),
      );
      semantics.dispose();
    });

    testWidgets('after an edit the list reloads from the API and confirms', (
      tester,
    ) async {
      final repository = await pumpLoaded(tester);
      expect(repository.fetchCount, 1);

      await tester.tap(tile(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inactive'));
      await tapSave(tester);

      expect(find.byType(EmployeeFormScreen), findsNothing);
      expect(
        find.widgetWithText(SnackBar, 'Priya Sharma updated'),
        findsOneWidget,
      );
      expect(repository.fetchCount, 2);
      // Inactive now, so the server's flag (here: the fake's) turns green off.
      expect(_tileCard(tester, 2).color, isNot(AppColors.highlightBackground));
      expect(
        find.text('12 employees · 8 active · 4 highlighted'),
        findsOneWidget,
      );
    });

    testWidgets('a new long-serving employee comes back green', (tester) async {
      final repository = await pumpLoaded(tester);

      await tester.tap(find.byKey(const ValueKey('add-employee-fab')));
      await tester.pumpAndSettle();
      await fillEmployeeForm(tester);
      await pickJoiningDate(tester, '06/17/2019');
      await tapSave(tester);

      expect(
        find.widgetWithText(SnackBar, 'Anita Desai added'),
        findsOneWidget,
      );
      expect(repository.writes, ['create']);
      expect(repository.fetchCount, 2);
      await tester.ensureVisible(tile(13));
      expect(_tileCard(tester, 13).color, AppColors.highlightBackground);
      expect(
        find.text('13 employees · 10 active · 6 highlighted'),
        findsOneWidget,
      );
    });

    testWidgets('deleting removes the row and confirms', (tester) async {
      final repository = await pumpLoaded(tester);

      await tester.tap(tile(2));
      await tester.pumpAndSettle();
      await tester.tap(formField('delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('delete-confirm-button')));
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(SnackBar, 'Priya Sharma deleted'),
        findsOneWidget,
      );
      expect(repository.writes, ['delete 2']);
      expect(tile(2), findsNothing);
      expect(
        find.text('11 employees · 8 active · 4 highlighted'),
        findsOneWidget,
      );
    });

    testWidgets('Cancel goes back without reloading', (tester) async {
      final repository = await pumpLoaded(tester);

      await tester.tap(tile(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(EmployeeFormScreen), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(repository.fetchCount, 1);
    });
  });
}

Card _tileCard(WidgetTester tester, int id) =>
    tester.widget<Card>(find.byKey(ValueKey('employee-tile-$id')));
