import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bochki_schedule_app/src/domain/humans/human.dart';
import 'package:bochki_schedule_app/src/features/day_permutations/day_permutations_host.dart';
import 'package:bochki_schedule_app/src/features/day_permutations/day_permutations_operations.dart';
import 'day_permutations_view_model_test.dart' show FakeOperations;

class HostOperations extends FakeOperations {
  @override
  Future<DayPermutationsSnapshot> load(String id) async =>
      DayPermutationsSnapshot(
          dayName: 'День $id',
          humans: [Human(id: '1', name: 'Анна'), Human(id: '2', name: 'Борис')],
          widths: const []);
}

void main() {
  testWidgets('reopening refreshes the current day and clears the old draft',
      (tester) async {
    final key = GlobalKey<DayPermutationsHostState>();
    final operations = HostOperations();
    Widget host(String day) => MaterialApp(
        home: Scaffold(
            body: DayPermutationsHost(
                key: key, dayId: day, operations: operations, onClose: () {})));
    await tester.pumpWidget(host('1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сместить всех'));
    await tester.pumpAndSettle();
    expect(find.text('Перестановки: День 1'), findsOneWidget);
    await tester.pumpWidget(host('2'));
    await tester.pumpAndSettle();
    expect(find.text('Перестановки: День 2'), findsOneWidget);
    final row = find.byKey(const ValueKey('permutation_1'));
    expect(find.descendant(of: row, matching: find.text('Анна')),
        findsNWidgets(2));
  });
}
