import 'dart:async';

import 'package:bochki_schedule_app/src/features/day_permutations/day_permutations_operations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bochki_schedule_app/src/domain/humans/human.dart';
import 'package:bochki_schedule_app/src/features/day_permutations/day_permutations_view_model.dart';

void main() {
  test('completion after window disposal does not notify a disposed model',
      () async {
    final operations = DeferredPreviewOperations();
    final model =
        DayPermutationsViewModel([], operations: operations, dayId: '1');
    final result = model.preview();
    model.dispose();
    operations.completer.complete([]);
    expect(await result, isEmpty);
  });
  test('retry after a write failure never applies the permutation twice',
      () async {
    final operations = FakeOperations();
    final model =
        DayPermutationsViewModel([], operations: operations, dayId: '1');
    expect(await model.save(), isFalse);
    expect(model.awaitingFlush, isTrue);
    expect(operations.applies, 1);
    operations.failFlush = false;
    expect(await model.save(), isTrue);
    expect(operations.applies, 1);
    expect(operations.flushes, 2);
    model.dispose();
  });
  test('swap and shift preserve permutations, selection, and independent tabs',
      () {
    final model = DayPermutationsViewModel([
      Human(id: '1', name: 'А'),
      Human(id: '2', name: 'Б'),
      Human(id: '3', name: 'В'),
      Human(id: '4', name: 'Г', isAssistant: true),
      Human(id: '5', name: 'Д', isAssistant: true),
    ]);
    model.swap(trainer: false, currentId: '1', newId: '3');
    expect(model.participantMapping, {'1': '3', '2': '2', '3': '1'});
    expect(model.selectedParticipantId, '1');
    model.shift(trainer: false);
    expect(model.participantMapping, {'1': '1', '2': '3', '3': '2'});
    expect(model.trainerMapping, {'4': '4', '5': '5'});
    model.shift(trainer: true);
    expect(model.trainerMapping, {'4': '5', '5': '4'});
    expect(model.participantMapping, {'1': '1', '2': '3', '3': '2'});
    model.dispose();
  });
}

class DeferredPreviewOperations extends FakeOperations {
  final completer = Completer<List<String>>();
  @override
  Future<List<String>> preview(
          String id, Map<String, String> p, Map<String, String> t) =>
      completer.future;
}

class FakeOperations implements DayPermutationsOperations {
  int applies = 0;
  int flushes = 0;
  bool failFlush = true;
  @override
  Future<void> apply() async {
    applies++;
  }

  @override
  Future<void> flush() async {
    flushes++;
    if (failFlush) throw StateError('disk');
  }

  @override
  Future<DayPermutationsSnapshot> load(String id) async =>
      const DayPermutationsSnapshot(dayName: 'День', humans: [], widths: []);
  @override
  Future<List<String>> preview(
          String id, Map<String, String> p, Map<String, String> t) async =>
      [];
  @override
  Future<void> saveWidths(List<double> widths) async {}
}
