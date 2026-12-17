import '../procedure_sessions/list_procedure_sessions_with_conflicts_use_case.dart';
import '../procedure_sessions/procedure_session_conflict_message_formatter.dart';
import '../procedure_sessions/procedure_session_raw.dart';
import '../procedure_sessions/schedule_conflict_type.dart';
import 'list_workdays_use_case.dart';
import 'workday.dart';
import 'workday_validator.dart';
import 'workdays_validation_exception.dart';

abstract interface class WorkdayCopyRepository {
  Workday createWithSessions(Workday day, List<ProcedureSessionRaw> sessions);
}

final class WorkdayCopyPreview {
  const WorkdayCopyPreview(this.token, this.source, this.count, this.problems);

  final int token;
  final Workday source;
  final int count;
  final List<String> problems;

  bool get needsConfirmation => count == 0 || problems.isNotEmpty;
}

typedef _Draft = ({
  Workday day,
  Workday source,
  List<ProcedureSessionRaw> sessions,
  List<String> problems,
});

/// Only the main engine holds the pending snapshot for the singleton editor.
final class CreateWorkdayFromSourceUseCase {
  CreateWorkdayFromSourceUseCase(this.days, this.sessions, this.repository);

  final ListWorkdaysUseCase days;
  final ListProcedureSessionsWithConflictsUseCase sessions;
  final WorkdayCopyRepository repository;
  int _token = 0;
  _Draft? _pending;

  Future<WorkdayCopyPreview> prepare(Workday day, String sourceId) async {
    _pending = null;
    final token = ++_token;
    final draft = await _read(day, sourceId);
    if (token != _token) throw _changed;
    _pending = draft;
    return WorkdayCopyPreview(
        token, draft.source, draft.sessions.length, draft.problems);
  }

  static const _changed =
      WorkdaysValidationException('Расписание изменилось. Повторите создание.');

  Future<Workday> apply(int token) async {
    final draft = _pending;
    if (draft == null || token != _token) throw _changed;
    _pending = null;
    final current = await _read(draft.day, draft.source.id);
    if (token != _token ||
        current.source.name != draft.source.name ||
        current.source.calendarDate != draft.source.calendarDate ||
        current.problems.join('\n') != draft.problems.join('\n') ||
        current.sessions.length != draft.sessions.length) {
      throw _changed;
    }
    for (final (index, row) in current.sessions.indexed) {
      final old = draft.sessions[index];
      if ((
            row.id,
            row.startTime,
            row.procedureKindId,
            row.clientId,
            row.companionId
          ) !=
          (
            old.id,
            old.startTime,
            old.procedureKindId,
            old.clientId,
            old.companionId
          )) {
        throw _changed;
      }
    }
    return repository.createWithSessions(current.day, current.sessions);
  }

  Future<_Draft> _read(Workday day, String sourceId) async {
    final existing = await days.execute();
    final validated = WorkdayValidator.validateForSave(day.copyWith(id: 'new'),
        existingWorkdays: existing);
    final source = existing.where((d) => d.id == sourceId).firstOrNull;
    if (source == null) {
      throw const WorkdaysValidationException('Исходный день не найден.');
    }
    final rows =
        (await sessions.execute()).where((s) => s.dayId == sourceId).toList();
    final people = rows.map((r) => r.rich.participant).nonNulls;
    final assistants = rows.map((r) => r.rich.assistant).nonNulls;
    final kinds = rows.map((r) => r.rich.procedureKind).nonNulls;
    const formatter = ProcedureSessionConflictMessageFormatter();
    final messages = <String>{};
    for (final row in rows) {
      final s = row.rich;
      final kind = s.procedureKind?.name ?? s.procedureKindId;
      for (final conflict in row.conflicts) {
        final reason = formatter.format(conflict,
            humans: people, procedureKinds: kinds, assistants: assistants);
        final prefix = conflict.type == ScheduleConflictType.resourceOverload
            ? ''
            : '«$kind» — ';
        messages.add('${conflict.timeStart} — $prefix$reason');
      }
      if (s.isSelfAccompanied) {
        messages.add(
            '${s.startTime} — ${s.participant?.name ?? s.participantId} сопровождает себя в процедуре «$kind».');
      }
    }
    return (
      day: validated,
      source: source,
      sessions: rows.map((r) => r.raw).toList(),
      problems: List<String>.unmodifiable(messages.toList()..sort())
    );
  }
}
