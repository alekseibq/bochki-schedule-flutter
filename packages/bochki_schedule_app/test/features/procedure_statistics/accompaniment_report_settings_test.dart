import 'package:bochki_schedule_app/src/domain/procedure_kinds/procedure_kind.dart';
import 'package:bochki_schedule_app/src/features/procedure_statistics/accompaniment_report_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('explains that a previously opened report may block export',
      (tester) async {
    var closed = false;
    final model =
        AccompanimentReportViewModel(CallbackAccompanimentReportOperations(
      onLoad: () async => (kinds: <ProcedureKind>[], widths: <double>[]),
      onSetFlag: (_, __, ___) async {},
      onSetWidths: (_) async {},
      onOpen: () async => throw Exception('write failed'),
    ));
    await model.load();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: AccompanimentReportContent(
      viewModel: model,
      onClose: () => closed = true,
    ))));
    await tester.tap(find.text('Открыть docx'));
    await tester.pump();
    expect(find.textContaining('ранее созданный файл'), findsOneWidget);
    expect(
        find.textContaining('Закройте его и попробуйте снова'), findsOneWidget);
    expect(closed, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    model.dispose();
  });

  testWidgets(
      'closes after each successful open and remains open after failure',
      (tester) async {
    var calls = 0;
    var closes = 0;
    final model =
        AccompanimentReportViewModel(CallbackAccompanimentReportOperations(
      onLoad: () async => (kinds: <ProcedureKind>[], widths: <double>[]),
      onSetFlag: (_, __, ___) async {},
      onSetWidths: (_) async {},
      onOpen: () async {
        calls++;
        if (calls == 2) throw StateError('cannot open');
      },
    ));
    await model.load();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: AccompanimentReportContent(
                viewModel: model, onClose: () => closes++))));
    await tester.tap(find.text('Открыть docx'));
    await tester.pump();
    expect(closes, 1);
    await tester.tap(find.text('Открыть docx'));
    await tester.pump();
    expect(closes, 1);
    expect(find.textContaining('Не удалось открыть отчёт'), findsOneWidget);
    await tester.tap(find.text('Открыть docx'));
    await tester.pump();
    expect(closes, 2);
    expect(find.textContaining('Не удалось открыть отчёт'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    model.dispose();
  });

  for (final screenWidth in [1000.0, 500.0]) {
    testWidgets('column boundaries follow dragging at width $screenWidth',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(screenWidth, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      List<double>? saved;
      final model =
          AccompanimentReportViewModel(CallbackAccompanimentReportOperations(
        onLoad: () async => (kinds: <ProcedureKind>[], widths: <double>[]),
        onSetFlag: (_, __, ___) async {},
        onSetWidths: (widths) async {
          saved = List.of(widths);
        },
        onOpen: () async {},
      ));
      await model.load();
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: AccompanimentReportContent(
                  viewModel: model, onClose: () {}))));
      final first = find.byKey(const Key('accompaniment_column_resizer_0'));
      final second = find.byKey(const Key('accompaniment_column_resizer_1'));
      final firstX = tester.getCenter(first).dx;
      final secondX = tester.getCenter(second).dx;
      await tester.drag(first, const Offset(30, 0));
      await tester.pump();
      expect(tester.getCenter(first).dx, greaterThan(firstX + 5));
      expect(tester.getCenter(first).dx, lessThanOrEqualTo(firstX + 31));
      expect(tester.getCenter(second).dx, closeTo(secondX, 1));
      final movedFirst = tester.getCenter(first).dx;
      await tester.drag(first, const Offset(-30, 0));
      await tester.pump();
      expect(tester.getCenter(first).dx, lessThan(movedFirst - 5));
      await tester.drag(second, const Offset(25, 0));
      await tester.pump();
      expect(tester.getCenter(second).dx, greaterThan(secondX + 3));
      expect(tester.getCenter(second).dx, lessThanOrEqualTo(secondX + 26));
      final movedSecond = tester.getCenter(second).dx;
      await tester.drag(second, const Offset(-25, 0));
      await tester.pump();
      expect(tester.getCenter(second).dx, lessThan(movedSecond - 3));
      expect(saved, model.widths);
      await tester.pumpWidget(const SizedBox.shrink());
      model.dispose();
    });
  }

  test('column widths keep their minimum and reload from settings', () async {
    var saved = <double>[260, 160, 190];
    final operations = CallbackAccompanimentReportOperations(
      onLoad: () async => (kinds: <ProcedureKind>[], widths: saved),
      onSetFlag: (_, __, ___) async {},
      onSetWidths: (widths) async {
        saved = List.of(widths);
      },
      onOpen: () async {},
    );
    final model = AccompanimentReportViewModel(operations);
    await model.load();
    await model.resize(0, -1000, 500);
    expect(model.widths[0], 120);
    await model.resize(1, 1000, 500);
    expect(model.widths[2], 100);
    final reopened = AccompanimentReportViewModel(operations);
    await reopened.load();
    expect(reopened.widths, saved);
    model.dispose();
    reopened.dispose();
  });

  testWidgets('saves each flag and closes only after document opens',
      (tester) async {
    final calls = <String>[];
    var closed = false;
    final kind = ProcedureKind(
        id: '1', name: 'Бочка', patternId: 'single', participantBusyTime: 30);
    final model =
        AccompanimentReportViewModel(CallbackAccompanimentReportOperations(
      onLoad: () async => (kinds: [kind], widths: <double>[]),
      onSetFlag: (id, client, value) async {
        calls.add('$id/$client/$value');
      },
      onSetWidths: (_) async {},
      onOpen: () async {
        calls.add('open');
      },
    ));
    await model.load();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: AccompanimentReportContent(
                viewModel: model,
                onClose: () {
                  closed = true;
                }))));
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    expect(calls, ['1/true/false']);
    expect(model.kinds.single.includeClientInAccompanimentStatistics, isFalse);
    expect(
        model.kinds.single.includeCompanionInAccompanimentStatistics, isTrue);
    await tester.tap(find.text('Открыть docx'));
    await tester.pump();
    expect(calls, ['1/true/false', 'open']);
    expect(closed, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    model.dispose();
  });
}
