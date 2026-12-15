import 'package:flutter/foundation.dart';

import '../../domain/humans/human.dart';
import '../../domain/named_directory/named_directory_entry.dart';
import 'day_permutations_operations.dart';

/// The two independent drafts held while the user edits one day's schedule.
final class DayPermutationsViewModel extends ChangeNotifier {
  DayPermutationsViewModel(Iterable<Human> humans,
      {this.operations, this.dayId})
      : participants = _sorted(humans.where((human) => human.isParticipant)),
        trainers = _sorted(humans.where((human) => human.isAssistant)) {
    participantMapping = {
      for (final person in participants) person.id: person.id
    };
    trainerMapping = {for (final person in trainers) person.id: person.id};
  }

  final List<Human> participants;
  final List<Human> trainers;
  final DayPermutationsOperations? operations;
  final String? dayId;
  bool saving = false;
  bool awaitingFlush = false;
  bool _disposed = false;
  String? error;
  late final Map<String, String> participantMapping;
  late final Map<String, String> trainerMapping;
  String? selectedParticipantId;
  String? selectedTrainerId;

  Future<List<String>?> preview() async {
    saving = true;
    error = null;
    _notify();
    try {
      return await operations!
          .preview(dayId!, Map.of(participantMapping), Map.of(trainerMapping));
    } catch (_) {
      error =
          'Не удалось подготовить перестановки. Проверьте данные и повторите попытку.';
      return null;
    } finally {
      saving = false;
      _notify();
    }
  }

  Future<bool> save() async {
    saving = true;
    error = null;
    _notify();
    try {
      if (!awaitingFlush) {
        await operations!.apply();
        awaitingFlush = true;
      }
      await operations!.flush();
      awaitingFlush = false;
      return true;
    } catch (_) {
      error = awaitingFlush
          ? 'Не удалось записать файл проекта. Повторите запись.'
          : 'Не удалось применить перестановки.';
      return false;
    } finally {
      saving = false;
      _notify();
    }
  }

  static List<Human> _sorted(Iterable<Human> people) {
    final result = people.toList()
      ..sort((a, b) {
        final byName = NamedDirectoryEntry.sortKeyForName(a.name)
            .compareTo(NamedDirectoryEntry.sortKeyForName(b.name));
        return byName != 0 ? byName : a.id.compareTo(b.id);
      });
    return List.unmodifiable(result);
  }

  void select({required bool trainer, required String id}) {
    if (trainer) {
      selectedTrainerId = id;
    } else {
      selectedParticipantId = id;
    }
    _notify();
  }

  void swap(
      {required bool trainer,
      required String currentId,
      required String newId}) {
    final mapping = trainer ? trainerMapping : participantMapping;
    if (!mapping.containsKey(currentId) || !mapping.containsValue(newId)) {
      throw ArgumentError('Unknown person');
    }
    final otherId =
        mapping.entries.firstWhere((entry) => entry.value == newId).key;
    final previous = mapping[currentId]!;
    mapping[currentId] = newId;
    mapping[otherId] = previous;
    select(trainer: trainer, id: currentId);
  }

  void shift({required bool trainer}) {
    final people = trainer ? trainers : participants;
    final mapping = trainer ? trainerMapping : participantMapping;
    if (people.length < 2) return;
    final values = [for (final person in people) mapping[person.id]!];
    for (var index = 0; index < people.length; index++) {
      mapping[people[index].id] =
          values[(index + people.length - 1) % people.length];
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
