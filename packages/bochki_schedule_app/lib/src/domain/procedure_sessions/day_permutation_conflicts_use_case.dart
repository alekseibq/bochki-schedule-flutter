import '../assistants/list_assistants_use_case.dart';
import '../humans/list_humans_use_case.dart';
import '../humans/human.dart';
import '../program_settings/get_program_settings_use_case.dart';
import 'list_rich_procedure_sessions_use_case.dart';
import 'procedure_session_conflict_calculator.dart';
import 'procedure_session_raw.dart';
import 'procedure_session_rich.dart';
import 'procedure_session_time.dart';
import 'schedule_conflict.dart';
import 'schedule_conflict_type.dart';

/// Calculates new problems against the full day before committing a draft.
final class DayPermutationConflictsUseCase {
  const DayPermutationConflictsUseCase({
    required this.sessions,
    required this.humans,
    required this.assistants,
    required this.settings,
  });

  final ListRichProcedureSessionsUseCase sessions;
  final ListHumansUseCase humans;
  final ListAssistantsUseCase assistants;
  final GetProgramSettingsUseCase settings;

  Future<List<String>> execute(
      String dayId, List<ProcedureSessionRaw> changes) async {
    final before =
        (await sessions.execute()).where((s) => s.dayId == dayId).toList();
    final people = await humans.execute();
    final companions = await assistants.execute();
    final replacements = {for (final item in changes) item.id: item};
    final after = [
      for (final session in before)
        if (replacements[session.id] case final raw?)
          ProcedureSessionRich(
              raw: raw,
              day: session.day,
              participant: people
                  .where((person) =>
                      person.id == raw.clientId &&
                      person.hasProcedureRole(ProcedureRole.client))
                  .firstOrNull,
              assistant: companions
                  .where((person) => person.id == raw.companionId)
                  .firstOrNull,
              procedureKind: session.procedureKind)
        else
          session
    ];
    final config = await settings.execute();
    const calculator = ProcedureSessionConflictCalculator();
    final old = calculator.calculate(before, programSettings: config);
    final current = calculator.calculate(after, programSettings: config);
    final messages = <String>{};
    for (final conflict in current) {
      if (!_isNew(conflict, old, before, after)) continue;
      final session =
          after.firstWhere((s) => s.id == conflict.procedureSessionId);
      final name =
          people.where((p) => p.id == conflict.humanId).firstOrNull?.name;
      final related = after.where((other) =>
          other.id != session.id &&
          conflict.humanId != null &&
          (conflict.humanId == other.participantId ||
              conflict.humanId == other.assistantId) &&
          other.dayId == session.dayId &&
          ProcedureSessionTime.toMinutes(other.startTime) <
              ProcedureSessionTime.toMinutes(conflict.timeFinish) &&
          _finishFor(other, conflict.humanId!) >
              ProcedureSessionTime.toMinutes(conflict.timeStart));
      final procedures = {
        session.procedureKind?.name ?? session.procedureKindId,
        ...related.map((s) => s.procedureKind?.name ?? s.procedureKindId)
      }.join(', ');
      messages.add(
          '${conflict.timeStart} — ${name == null ? '' : '$name: '}$procedures: ${conflict.message ?? 'пересечение расписания'}.');
    }
    final previousSelf =
        before.where(_isSelf).map((s) => '${s.id}|${s.participantId}').toSet();
    for (final session in after.where(_isSelf)) {
      if (previousSelf.contains('${session.id}|${session.participantId}')) {
        continue;
      }
      messages.add(
          '${session.startTime} — ${session.participant?.name ?? session.participantId}: сопровождает себя в процедуре «${session.procedureKind?.name ?? session.procedureKindId}».');
    }
    return messages.toList()..sort();
  }

  bool _isSelf(ProcedureSessionRich s) =>
      s.participantId != null && s.participantId == s.assistantId;

  int _finishFor(ProcedureSessionRich session, String personId) {
    final ends = <int>[
      if (session.participantId == personId)
        ProcedureSessionTime.toMinutes(session.finishTime ?? session.startTime),
      if (session.assistantId == personId)
        ProcedureSessionTime.toMinutes(
            session.assistantFinishTime ?? session.startTime),
    ];
    return ends.isEmpty ? 0 : ends.reduce((a, b) => a > b ? a : b);
  }

  Set<String> _active(ScheduleConflict conflict,
          List<ProcedureSessionRich> sessions, int minute) =>
      {
        for (final session in sessions)
          if (conflict.humanId != null &&
              (session.participantId == conflict.humanId ||
                  session.assistantId == conflict.humanId) &&
              ProcedureSessionTime.toMinutes(session.startTime) <= minute &&
              _finishFor(session, conflict.humanId!) > minute)
            session.id,
      };

  bool _isNew(ScheduleConflict current, List<ScheduleConflict> old,
      List<ProcedureSessionRich> before, List<ProcedureSessionRich> after) {
    final same = old
        .where((c) =>
            c.type == current.type &&
            c.resourceType == current.resourceType &&
            c.resourceId == current.resourceId &&
            c.procedureSessionId == current.procedureSessionId &&
            c.message == current.message)
        .toList();
    if (current.type != ScheduleConflictType.resourceOverload) {
      return !same.any((c) =>
          c.timeStart == current.timeStart &&
          c.timeFinish == current.timeFinish);
    }
    final start = ProcedureSessionTime.toMinutes(current.timeStart);
    final end = ProcedureSessionTime.toMinutes(current.timeFinish);
    for (var minute = start; minute < end; minute++) {
      final oldActive = _active(current, before, minute);
      final newActive = _active(current, after, minute);
      if (current.humanId != null &&
          (oldActive.length != newActive.length ||
              !oldActive.containsAll(newActive))) {
        return true;
      }
      if (!same.any((c) =>
          ProcedureSessionTime.toMinutes(c.timeStart) <= minute &&
          ProcedureSessionTime.toMinutes(c.timeFinish) > minute)) return true;
    }
    return false;
  }
}
