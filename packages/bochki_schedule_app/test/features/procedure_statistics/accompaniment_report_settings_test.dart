import 'package:bochki_schedule_app/src/domain/procedure_kinds/procedure_kind.dart';
import 'package:bochki_schedule_app/src/features/procedure_statistics/accompaniment_report_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
