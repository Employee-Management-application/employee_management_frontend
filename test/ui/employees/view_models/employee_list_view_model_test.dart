import 'package:employee_management/data/exceptions.dart';
import 'package:employee_management/data/repositories/fake_employee_repository.dart';
import 'package:employee_management/ui/employees/view_models/employee_list_state.dart';
import 'package:employee_management/ui/employees/view_models/employee_list_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_data.dart';

void main() {
  late FakeEmployeeRepository repository;
  late EmployeeListViewModel viewModel;
  late List<EmployeeListState> states;

  final firstList = testEmployeeList([testEmployee(id: 1)]);
  final secondList = testEmployeeList([
    testEmployee(id: 1),
    testEmployee(id: 2),
  ]);

  setUp(() {
    repository = FakeEmployeeRepository(data: firstList, delay: Duration.zero);
    viewModel = EmployeeListViewModel(repository);
    states = [];
    viewModel.addListener(() => states.add(viewModel.state));
  });

  tearDown(() => viewModel.dispose());

  test('starts in the loading state', () {
    expect(viewModel.state, isA<EmployeeListLoading>());
  });

  test('load() goes Loading → Loaded', () async {
    await viewModel.load();

    expect(states, [isA<EmployeeListLoading>(), isA<EmployeeListLoaded>()]);
    expect((viewModel.state as EmployeeListLoaded).data, same(firstList));
  });

  test(
    'a failed load() goes Loading → Error with the exception message',
    () async {
      repository.error = const NetworkException('Backend is down');

      await viewModel.load();

      expect(states, [isA<EmployeeListLoading>(), isA<EmployeeListError>()]);
      expect((viewModel.state as EmployeeListError).message, 'Backend is down');
    },
  );

  test('an unexpected error shows a generic message', () async {
    repository.error = StateError('boom');

    await viewModel.load();

    expect(
      (viewModel.state as EmployeeListError).message,
      EmployeeListViewModel.genericErrorMessage,
    );
  });

  test('load() after an error recovers', () async {
    repository.error = const ApiException(500, 'Server Error');
    await viewModel.load();
    expect(viewModel.state, isA<EmployeeListError>());

    repository.error = null;
    await viewModel.load();

    expect(viewModel.state, isA<EmployeeListLoaded>());
    expect(repository.fetchCount, 2);
  });

  test('load() is ignored while a load is already running', () async {
    final first = viewModel.load();
    final second = viewModel.load();
    await Future.wait([first, second]);

    expect(repository.fetchCount, 1);
    expect(viewModel.state, isA<EmployeeListLoaded>());
  });

  test('refresh() replaces the data without a loading state', () async {
    await viewModel.load();
    states.clear();
    repository.data = secondList;

    await viewModel.refresh();

    expect(states, everyElement(isA<EmployeeListLoaded>()));
    expect((viewModel.state as EmployeeListLoaded).data, same(secondList));
    expect(viewModel.takeRefreshError(), isNull);
  });

  test(
    'a failed refresh() keeps the old data and reports the error once',
    () async {
      await viewModel.load();
      states.clear();
      repository.error = const NetworkException('Backend is down');

      await viewModel.refresh();

      expect(states, everyElement(isA<EmployeeListLoaded>()));
      expect((viewModel.state as EmployeeListLoaded).data, same(firstList));
      expect(viewModel.takeRefreshError(), 'Backend is down');
      expect(viewModel.takeRefreshError(), isNull);
    },
  );

  test('refresh() from the error state behaves like load()', () async {
    repository.error = const NetworkException('Backend is down');
    await viewModel.load();
    repository.error = null;
    states.clear();

    await viewModel.refresh();

    expect(states, [isA<EmployeeListLoading>(), isA<EmployeeListLoaded>()]);
  });

  test('a fetch finishing after dispose does not throw', () async {
    final slowRepository = FakeEmployeeRepository(
      data: firstList,
      delay: const Duration(milliseconds: 20),
    );
    final slowViewModel = EmployeeListViewModel(slowRepository);

    final pending = slowViewModel.load();
    slowViewModel.dispose();

    await expectLater(pending, completes);
  });

  group('form view models', () {
    test('no departments before the list has loaded', () {
      expect(viewModel.departments, isEmpty);
    });

    test('departments are distinct and sorted', () async {
      repository.data = fixtureEmployeeList();

      await viewModel.load();

      expect(viewModel.departments, [
        'Customer Support',
        'Engineering',
        'Finance',
        'Human Resources',
        'Marketing',
        'Operations',
        'Sales',
      ]);
    });

    test('formViewModel() adds or edits, with the departments', () async {
      repository.data = fixtureEmployeeList();
      await viewModel.load();
      final priya = repository.data!.employees.firstWhere((e) => e.id == 2);

      final add = viewModel.formViewModel();
      final edit = viewModel.formViewModel(employee: priya);
      addTearDown(add.dispose);
      addTearDown(edit.dispose);

      expect(add.isEditing, isFalse);
      expect(edit.employee, same(priya));
      expect(add.departmentSuggestions, viewModel.departments);
    });

    test('the form saves through the same repository', () async {
      await viewModel.load();
      final form = viewModel.formViewModel(employee: testEmployee(id: 1));
      addTearDown(form.dispose);

      await form.save();

      expect(repository.writes, ['update 1']);
    });
  });
}
