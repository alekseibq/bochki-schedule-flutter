import 'package:bochki_schedule_app/src/domain/workdays/create_workday_from_source_use_case.dart';
import 'package:bochki_schedule_app/src/domain/workdays/workday.dart';
import 'package:bochki_schedule_app/src/features/workdays/workdays_content.dart';
import 'package:bochki_schedule_app/src/features/workdays/workdays_operations.dart';
import 'package:bochki_schedule_app/src/features/workdays/workdays_view_model.dart';
import 'package:bochki_schedule_app/src/features/workdays/workday_form_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _WorkdaysOperations implements WorkdaysOperations {
  List<double> widths = [260, 160, 100, 90];
  bool failCreate = false;
  @override
  Future<List<Workday>> list() async => days;
  final days = <Workday>[];
  int copies = 0;
  int count = 1;
  List<String> problems = [];
  @override
  Future<WorkdayCopyPreview> prepareCopy(Workday day, String sourceId) async =>
      WorkdayCopyPreview(
          7, days.firstWhere((d) => d.id == sourceId), count, problems);
  @override
  Future<Workday> applyCopy(int token) async {
    expect(token, 7);
    copies++;
    return days.first.copyWith(id: '8', name: 'Копия');
  }

  @override
  Future<Workday> create(Workday workday) async {
    if (failCreate) throw StateError('offline');
    return workday;
  }

  @override
  Future<Workday> update(Workday workday) async => workday;
  @override
  Future<int> countReferences(String id) async => 0;
  @override
  Future<void> delete(String id) async {}
  @override
  Future<List<double>> loadColumnWidths() async => widths;
  @override
  Future<void> saveColumnWidths(List<double> value) async =>
      widths = List.of(value);
}

void main() {
  for (final empty in [true, false]) {
    testWidgets('explicit choice, cancel, confirm and reset (empty: $empty)',
        (tester) async {
      final ops = _WorkdaysOperations()
        ..days.add(
            Workday(id: '1', name: 'Источник', calendarDate: DateTime(2026)))
        ..count = empty ? 0 : 1
        ..problems = empty ? [] : ['09:00 — Не назначен участник.'];
      final vm = WorkdaysViewModel.fromOperations(ops);
      await vm.loadWorkdays();
      Workday? saved;
      Future<void> open(int session, {bool edit = false}) =>
          tester.pumpWidget(MaterialApp(
              home: Scaffold(
                  body: WorkdayFormContent(
                      key: ValueKey(session),
                      viewModel: vm,
                      initialWorkday: vm.suggestDraftWorkday(),
                      isEditing: edit,
                      onSaved: (day) => saved = day,
                      onCancel: () {}))));
      Future<void> tap(String label) async {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      DropdownButton<String> dropdown() =>
          tester.widget(find.byType(DropdownButton<String>));
      await open(1);
      expect(dropdown().onChanged, isNull);
      await tap('На основе дня');
      expect(dropdown().onChanged, isNotNull);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull);
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tap('Источник — 01.01.2026');
      await tap('С новым расписанием');
      expect(dropdown().onChanged, isNull);
      await tap('На основе дня');
      expect(dropdown().value, '1');
      await tap('Создать');
      final button = empty ? 'Создать пустой день' : 'Создать всё равно';
      expect(find.text(button), findsOneWidget);
      if (!empty) expect(find.text(ops.problems.single), findsOneWidget);
      await tap('Отмена');
      expect(saved, isNull);
      expect(ops.copies, 0);
      expect(dropdown().value, '1');
      await tap('Создать');
      await tap(button);
      expect(saved?.id, '8');
      expect(ops.copies, 1);
      await open(2);
      expect(dropdown().onChanged, isNull);
      expect(dropdown().value, isNull);
      await open(3, edit: true);
      expect(find.text('На основе дня'), findsNothing);
    });
  }

  testWidgets(
      'restores old widths, resizes adjacent columns, and persists them',
      (tester) async {
    final operations = _WorkdaysOperations();
    final viewModel = WorkdaysViewModel.fromOperations(operations);
    final initial = await viewModel.loadColumnWidths();
    Future<void> pumpContent(List<double> widths) =>
        tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SizedBox(
                  width: 800,
                  height: 500,
                  child: WorkdaysContent(
                    viewModel: viewModel,
                    columnWidths: widths,
                    onColumnWidthsChanged: viewModel.saveColumnWidths,
                    onOpenCreate: () {},
                    onOpenEdit: (_) {},
                    onOpenReorder: (_) {},
                  ))),
        ));
    await pumpContent(initial);
    final first = find.byKey(const Key('workdays_column_resizer_0'));
    final second = find.byKey(const Key('workdays_column_resizer_1'));
    final oldFirst = tester.getCenter(first).dx;
    final oldSecond = tester.getCenter(second).dx;
    await tester.drag(first, const Offset(30, 0));
    await tester.pump();
    expect(operations.widths, [290, 130, 116, 100, 90]);
    expect(tester.getCenter(first).dx, oldFirst + 30);
    expect(tester.getCenter(second).dx, oldSecond);
    await pumpContent(await viewModel.loadColumnWidths());
    expect(tester.getCenter(first).dx, oldFirst + 30);
    await tester.pumpWidget(const SizedBox.shrink());
    viewModel.dispose();
  });

  testWidgets('shows a failed save inside the standalone workday form',
      (tester) async {
    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    final operations = _WorkdaysOperations()..failCreate = true;
    final viewModel = WorkdaysViewModel.fromOperations(operations);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: WorkdayFormContent(
          viewModel: viewModel,
          initialWorkday: Workday(
            id: 'new',
            name: 'Черновик',
            calendarDate: DateTime(2026, 1, 2),
          ),
          isEditing: false,
          onSaved: (_) {},
          onCancel: () {},
        ),
      ),
    ));

    await tester.enterText(find.byKey(const Key('workday_name_field')), 'День');
    await tester.tap(find.text('Создать'));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось сохранить изменения.'), findsOneWidget);
    expect(viewModel.actionErrorMessage, isNull);
    final details = find.byKey(const Key('workday_error_details'));
    expect(details, findsOneWidget);
    await tester.tap(details);
    await tester.pumpAndSettle();
    expect(find.text('Подробности ошибки'), findsOneWidget);
    expect(find.textContaining('Bad state: offline'), findsOneWidget);
    await tester.tap(find.text('Копировать'));
    await tester.pump();
    expect(copiedText, contains('Bad state: offline'));
    expect(copiedText, contains('workdays_content_test.dart'));
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('workday_name_field')), 'Новый');
    await tester.pump();
    expect(find.byKey(const Key('workday_error_details')), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    viewModel.dispose();
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });
}
