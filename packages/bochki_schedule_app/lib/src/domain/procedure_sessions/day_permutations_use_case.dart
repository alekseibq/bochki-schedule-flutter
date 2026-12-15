import '../humans/humans_repository.dart';
import '../humans/human.dart';
import '../workdays/workdays_repository.dart';
import 'procedure_session_raw.dart';
import 'procedure_sessions_repository.dart';

/// Validates and applies both permutations from the original day's snapshot.
final class DayPermutationsUseCase {
  const DayPermutationsUseCase({
    required ProcedureSessionsRepository sessions,
    required HumansRepository humans,
    required WorkdaysRepository workdays,
  })  : _sessions = sessions,
        _humans = humans,
        _workdays = workdays;

  final ProcedureSessionsRepository _sessions;
  final HumansRepository _humans;
  final WorkdaysRepository _workdays;

  Future<List<ProcedureSessionRaw>> prepare({
    required String dayId,
    required Map<String, String> participants,
    required Map<String, String> trainers,
  }) async {
    if (!(await _workdays.list()).any((day) => day.id == dayId)) {
      throw StateError('День не найден.');
    }
    final people = await _humans.list();
    _validate(
        participants, people.where((h) => h.isParticipant).map((h) => h.id));
    _validate(trainers, people.where((h) => h.isAssistant).map((h) => h.id));
    final sessions = await _sessions.list();
    for (final session in sessions.where((s) => s.dayId == dayId)) {
      final targetId = participants[session.clientId];
      if (targetId != null &&
          targetId != session.clientId &&
          !people.any((h) =>
              h.id == targetId && h.hasProcedureRole(ProcedureRole.client))) {
        throw StateError('Человек не может быть клиентом процедуры.');
      }
    }
    return [
      for (final session in sessions)
        if (session.dayId == dayId &&
            ((participants[session.clientId] ?? session.clientId) !=
                    session.clientId ||
                (trainers[session.companionId] ?? session.companionId) !=
                    session.companionId))
          session.copyWith(
            clientId: participants[session.clientId],
            companionId: trainers[session.companionId],
          ),
    ];
  }

  Future<void> apply(List<ProcedureSessionRaw> changes) async {
    if (changes.isNotEmpty) await _sessions.updateMany(changes);
  }

  void _validate(Map<String, String> mapping, Iterable<String> ids) {
    final expected = ids.toSet();
    if (mapping.length != expected.length ||
        !mapping.keys.toSet().containsAll(expected) ||
        mapping.values.toSet().length != expected.length ||
        !mapping.values.toSet().containsAll(expected)) {
      throw StateError('Список людей изменился или перестановка некорректна.');
    }
  }
}
