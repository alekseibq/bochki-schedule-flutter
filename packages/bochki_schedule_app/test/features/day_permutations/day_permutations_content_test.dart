import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bochki_schedule_app/src/domain/humans/human.dart';
import 'package:bochki_schedule_app/src/features/day_permutations/day_permutations_content.dart';
import 'package:bochki_schedule_app/src/features/day_permutations/day_permutations_view_model.dart';
import 'day_permutations_view_model_test.dart' show FakeOperations;

void main() {
  testWidgets(
      'double click opens select, swap closes it and keeps row selected',
      (tester) async {
    final vm = DayPermutationsViewModel(
        [Human(id: '1', name: 'Анна'), Human(id: '2', name: 'Борис')]);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 650,
                height: 500,
                child: DayPermutationsContent(
                    viewModel: vm,
                    dayName: 'День',
                    widths: const [],
                    saveWidths: (_) async {},
                    onClose: () {})))));
    await tester.tap(find.byKey(const ValueKey('permutation_1')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const ValueKey('permutation_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('permutation_select_1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('permutation_select_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Борис').last);
    await tester.pumpAndSettle();
    expect(vm.participantMapping, {'1': '2', '2': '1'});
    expect(vm.selectedParticipantId, '1');
    expect(find.byKey(const ValueKey('permutation_select_1')), findsNothing);
    vm.dispose();
  });

  testWidgets(
      'conflicts need confirmation and failed flush retries without reapplying',
      (tester) async {
    final ops = ConflictOperations();
    final vm = DayPermutationsViewModel([Human(id: '1', name: 'Анна')],
        operations: ops, dayId: '10');
    final key = GlobalKey<DayPermutationsContentState>();
    var closed = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 650,
                height: 500,
                child: DayPermutationsContent(
                    key: key,
                    viewModel: vm,
                    dayName: 'День',
                    widths: const [],
                    saveWidths: (_) async {},
                    onClose: () {
                      closed = true;
                    })))));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Обнаружены новые конфликты'), findsOneWidget);
    expect(await key.currentState!.requestClose(), isFalse);
    await tester.tap(find.text('Сохранить с конфликтами'));
    await tester.pumpAndSettle();
    expect(find.text('Повторить запись'), findsOneWidget);
    expect(ops.applies, 1);
    expect(closed, false);
    ops.failFlush = false;
    await tester.tap(find.text('Повторить запись'));
    await tester.pumpAndSettle();
    expect(ops.applies, 1);
    expect(closed, true);
    vm.dispose();
  });
}

class ConflictOperations extends FakeOperations {
  @override
  Future<List<String>> preview(
          String id, Map<String, String> p, Map<String, String> t) async =>
      ['10:00 — конфликт'];
}
