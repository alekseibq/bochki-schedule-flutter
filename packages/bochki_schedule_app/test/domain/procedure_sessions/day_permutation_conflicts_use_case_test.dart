import 'package:flutter_test/flutter_test.dart';
import 'package:bochki_schedule_domain/bochki_schedule_domain.dart';
import 'package:bochki_schedule_app/src/domain/assistants/assistant.dart';
import 'package:bochki_schedule_app/src/domain/assistants/assistants_repository.dart';
import 'package:bochki_schedule_app/src/domain/assistants/list_assistants_use_case.dart';
import 'package:bochki_schedule_app/src/domain/humans/list_humans_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_kinds/list_procedure_kinds_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_kinds/procedure_kind.dart';
import 'package:bochki_schedule_app/src/domain/procedure_kinds/procedure_kinds_repository.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/day_permutation_conflicts_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/list_procedure_sessions_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/list_rich_procedure_sessions_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/procedure_session_raw.dart';
import 'package:bochki_schedule_app/src/domain/program_settings/get_program_settings_use_case.dart';
import 'package:bochki_schedule_app/src/domain/program_settings/program_settings_repository.dart';
import 'package:bochki_schedule_app/src/domain/workdays/list_workdays_use_case.dart';
import 'day_permutations_use_case_test.dart'
    show HumansFake, DaysFake, SessionsFake;

class AssistantsFake implements AssistantsRepository {
  @override
  Future<List<Assistant>> list() async =>
      [Assistant(id: '3', name: 'В'), Assistant(id: '4', name: 'Г')];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class KindsFake implements ProcedureKindsRepository {
  @override
  Future<List<ProcedureKind>> list() async => [
        ProcedureKind(
            id: '100',
            name: 'Массаж',
            patternId: 'curated',
            participantBusyTime: 60,
            assistantBusyTime: 60),
        ProcedureKind(
            id: '101',
            name: 'Баня',
            patternId: 'curated',
            participantBusyTime: 60,
            assistantBusyTime: 60),
        ProcedureKind(
            id: '102',
            name: 'Медитация',
            patternId: 'grouped',
            participantBusyTime: 60,
            assistantBusyTime: 60),
      ];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class SettingsFake implements ProgramSettingsRepository {
  @override
  Future<ProgramSettings> get() async => ProgramSettings.defaults;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

DayPermutationConflictsUseCase makeCase(SessionsFake repo) {
  final humans = ListHumansUseCase(HumansFake());
  final assistants = ListAssistantsUseCase(AssistantsFake());
  return DayPermutationConflictsUseCase(
      sessions: ListRichProcedureSessionsUseCase(
          listProcedureSessionsUseCase: ListProcedureSessionsUseCase(repo),
          listWorkdaysUseCase: ListWorkdaysUseCase(DaysFake()),
          listHumansUseCase: humans,
          listProcedureKindsUseCase: ListProcedureKindsUseCase(KindsFake()),
          listAssistantsUseCase: assistants),
      humans: humans,
      assistants: assistants,
      settings: GetProgramSettingsUseCase(SettingsFake()));
}

void main() {
  test('a grouped procedure remains one group when its leader changes',
      () async {
    final repo = SessionsFake();
    repo.entries.clear();
    repo.entries.addAll([
      ProcedureSessionRaw(
          id: '21',
          dayId: '10',
          clientId: '1',
          companionId: '3',
          startTime: '10:00',
          procedureKindId: '102'),
      ProcedureSessionRaw(
          id: '22',
          dayId: '10',
          clientId: '2',
          companionId: '3',
          startTime: '10:00',
          procedureKindId: '102'),
    ]);
    final changed =
        repo.entries.map((s) => s.copyWith(companionId: '4')).toList();
    expect(await makeCase(repo).execute('10', changed), isEmpty);
  });
  test('detects self accompaniment absent from the general overlap calculator',
      () async {
    final repo = SessionsFake();
    final changed = repo.entries[1].copyWith(companionId: '3');
    final conflicts = await makeCase(repo).execute('10', [changed]);
    expect(
        conflicts
            .any((s) => s.contains('сопровождает себя') && s.contains('В')),
        isTrue);
  });
  test('reports a new overlap and does not report unchanged existing overlap',
      () async {
    final repo = SessionsFake();
    repo.entries.add(ProcedureSessionRaw(
        id: '24',
        dayId: '10',
        clientId: '2',
        companionId: '4',
        startTime: '10:00',
        procedureKindId: '101'));
    final useCase = makeCase(repo);
    expect(await useCase.execute('10', []), isEmpty);
    final changed =
        repo.entries.firstWhere((s) => s.id == '24').copyWith(companionId: '3');
    final conflicts = await useCase.execute('10', [changed]);
    expect(
        conflicts.any((s) =>
            s.contains('В') && s.contains('Массаж') && s.contains('Баня')),
        isTrue);
  });
}
