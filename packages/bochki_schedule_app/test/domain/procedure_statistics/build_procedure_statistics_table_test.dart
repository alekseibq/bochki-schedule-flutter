import 'package:bochki_schedule_app/src/domain/assistants/assistant.dart';
import 'package:bochki_schedule_app/src/domain/assistants/assistants_repository.dart';
import 'package:bochki_schedule_app/src/domain/assistants/list_assistants_use_case.dart';
import 'package:bochki_schedule_app/src/domain/humans/human.dart';
import 'package:bochki_schedule_app/src/domain/humans/humans_repository.dart';
import 'package:bochki_schedule_app/src/domain/humans/list_humans_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_kinds/list_procedure_kinds_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_kinds/procedure_kind.dart';
import 'package:bochki_schedule_app/src/domain/procedure_kinds/procedure_kinds_repository.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/list_procedure_sessions_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/list_rich_procedure_sessions_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/procedure_session_raw.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/procedure_sessions_repository.dart';
import 'package:bochki_schedule_app/src/domain/procedure_statistics/build_procedure_statistics_table_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_statistics/procedure_statistics_table.dart';
import 'package:bochki_schedule_app/src/domain/workdays/list_workdays_use_case.dart';
import 'package:bochki_schedule_app/src/domain/workdays/workday.dart';
import 'package:bochki_schedule_app/src/domain/workdays/workdays_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class HumansFake implements HumansRepository {
  @override
  Future<List<Human>> list() async => [
        Human(id: '1', name: 'Участник'),
        Human(
            id: '2',
            name: 'Сопровождающий',
            isParticipant: false,
            isAssistant: true)
      ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class KindsFake implements ProcedureKindsRepository {
  @override
  Future<List<ProcedureKind>> list() async => [
        ProcedureKind(
            id: '3',
            name: 'Бочка',
            patternId: 'curated',
            participantBusyTime: 30),
        ProcedureKind(
            id: '6', name: 'Бег', patternId: 'single', participantBusyTime: 30)
      ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DaysFake implements WorkdaysRepository {
  @override
  Future<List<Workday>> list() async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class AssistantsFake implements AssistantsRepository {
  @override
  Future<List<Assistant>> list() async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class SessionsFake implements ProcedureSessionsRepository {
  @override
  Future<List<ProcedureSessionRaw>> list() async => [
        ProcedureSessionRaw(
            id: '4',
            dayId: '5',
            clientId: '2',
            companionId: '1',
            procedureKindId: '3',
            startTime: '09:00'),
        ProcedureSessionRaw(
            id: '7',
            dayId: '8',
            clientId: '1',
            procedureKindId: '6',
            startTime: '10:00')
      ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('empty columns respect people, day and procedure role', () async {
    final people = ListHumansUseCase(HumansFake());
    final kinds = ListProcedureKindsUseCase(KindsFake());
    final days = ListWorkdaysUseCase(DaysFake());
    final rich = ListRichProcedureSessionsUseCase(
        listProcedureSessionsUseCase:
            ListProcedureSessionsUseCase(SessionsFake()),
        listWorkdaysUseCase: days,
        listHumansUseCase: people,
        listProcedureKindsUseCase: kinds,
        listAssistantsUseCase: ListAssistantsUseCase(AssistantsFake()));
    final build = BuildProcedureStatisticsTableUseCase(
        listWorkdaysUseCase: days,
        listHumansUseCase: people,
        listProcedureKindsUseCase: kinds,
        listRichProcedureSessionsUseCase: rich);
    final filtered = await build.execute(
        dayId: '5',
        peopleFilter: ProcedureStatisticsPeopleFilter.participants,
        mode: ProcedureStatisticsMode.participation);
    expect(filtered.people.map((person) => person.id), ['1']);
    expect(filtered.nonEmptyKindIds, isEmpty);
    expect(filtered.total(filtered.people.single), 0);
    for (final filter in [
      ProcedureStatisticsPeopleFilter.assistants,
      ProcedureStatisticsPeopleFilter.all
    ]) {
      final result = await build.execute(
          dayId: '5',
          peopleFilter: filter,
          mode: ProcedureStatisticsMode.participation);
      expect(result.nonEmptyKindIds, {'3'});
    }
    final onlyParticipants = await build.execute(
        dayId: '8',
        peopleFilter: ProcedureStatisticsPeopleFilter.assistants,
        mode: ProcedureStatisticsMode.participation);
    expect(onlyParticipants.nonEmptyKindIds, isEmpty);
    final otherDay = await build.execute(
        dayId: '6',
        peopleFilter: ProcedureStatisticsPeopleFilter.all,
        mode: ProcedureStatisticsMode.participation);
    expect(otherDay.nonEmptyKindIds, isEmpty);
    final assisting = await build.execute(
        dayId: '5',
        peopleFilter: ProcedureStatisticsPeopleFilter.all,
        mode: ProcedureStatisticsMode.assisting);
    expect(assisting.kinds.map((kind) => kind.id), ['3']);
    expect(assisting.nonEmptyKindIds, {'3'});
    final assistants = await build.execute(
        dayId: '5',
        peopleFilter: ProcedureStatisticsPeopleFilter.assistants,
        mode: ProcedureStatisticsMode.assisting);
    expect(assistants.nonEmptyKindIds, isEmpty);
  });
}
