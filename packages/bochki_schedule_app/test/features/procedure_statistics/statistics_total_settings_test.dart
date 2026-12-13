import 'package:bochki_schedule_app/src/domain/procedure_kinds/procedure_kind.dart';
import 'package:bochki_schedule_app/src/domain/procedure_statistics/procedure_statistics_table.dart';
import 'package:bochki_schedule_app/src/domain/humans/human.dart';
import 'package:bochki_schedule_app/src/features/procedure_statistics/statistics_total_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ProcedureKind kind(String id, String pattern, String name,
          {bool include = true}) =>
      ProcedureKind(
          id: id,
          patternId: pattern,
          name: name,
          participantBusyTime: 30,
          countInTotal: include);

  test('total excludes kinds whose flag is off', () {
    final person = Human(id: '1', name: 'Человек');
    final a = kind('2', 'single', 'Обычная');
    final b = kind('3', 'single', 'Служебная', include: false);
    final table = ProcedureStatisticsTable(
        people: [person], kinds: [a, b], counts: const {'1/2': 2, '1/3': 5});
    expect(table.total(person), 2);
  });

  testWidgets('groups procedures and saves an inclusion change',
      (tester) async {
    final kinds = [
      kind('1', 'single', 'Одиночная'),
      kind('2', 'curated', 'С сопровождением')
    ];
    final changes = <String>[];
    final model = StatisticsTotalViewModel(CallbackStatisticsTotalOperations(
      onLoad: () async => (kinds: kinds, widths: <double>[]),
      onSetIncluded: (id, value) async => changes.add('$id/$value'),
      onSetWidths: (_) async {},
    ));
    await model.load();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: StatisticsTotalContent(viewModel: model))));
    expect(tester.getTopLeft(find.text('С сопровождением')).dy,
        lessThan(tester.getTopLeft(find.text('Одиночная')).dy));
    expect(find.byType(Divider), findsNWidgets(2));
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    expect(changes, ['2/false']);
    expect(model.kinds.singleWhere((entry) => entry.id == '2').countInTotal,
        isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    model.dispose();
  });
}
