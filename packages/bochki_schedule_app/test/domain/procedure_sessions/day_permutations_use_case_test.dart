import 'package:flutter_test/flutter_test.dart';
import 'package:bochki_schedule_app/src/domain/humans/human.dart';
import 'package:bochki_schedule_app/src/domain/humans/humans_repository.dart';
import 'package:bochki_schedule_app/src/domain/workdays/workday.dart';
import 'package:bochki_schedule_app/src/domain/workdays/workdays_repository.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/day_permutations_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/procedure_session_raw.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/procedure_sessions_repository.dart';

class HumansFake implements HumansRepository {
  @override
  Future<List<Human>> list() async => [
        Human(id: '1', name: 'А'),
        Human(id: '2', name: 'Б'),
        Human(id: '3', name: 'В', isAssistant: true),
        Human(id: '4', name: 'Г', isAssistant: true),
      ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DaysFake implements WorkdaysRepository {
  @override
  Future<List<Workday>> list() async =>
      [Workday(id: '10', name: 'День', calendarDate: DateTime(2026))];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class SessionsFake implements ProcedureSessionsRepository {
  final entries = [
    ProcedureSessionRaw(
        id: '21',
        dayId: '10',
        clientId: '1',
        companionId: '3',
        startTime: '10:00',
        procedureKindId: '100'),
    ProcedureSessionRaw(
        id: '22',
        dayId: '10',
        clientId: '3',
        companionId: '4',
        startTime: '11:00',
        procedureKindId: '101'),
    ProcedureSessionRaw(
        id: '23',
        dayId: '11',
        clientId: '1',
        companionId: '3',
        startTime: '10:00',
        procedureKindId: '100'),
  ];
  List<ProcedureSessionRaw>? updated;
  @override
  Future<List<ProcedureSessionRaw>> list() async => entries;
  @override
  Future<void> updateMany(List<ProcedureSessionRaw> values) async {
    updated = values;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
      'applies both permutations only to the day and preserves trainer clients',
      () async {
    final sessions = SessionsFake();
    final useCase = DayPermutationsUseCase(
        sessions: sessions, humans: HumansFake(), workdays: DaysFake());
    final changes = await useCase.prepare(
        dayId: '10',
        participants: {'1': '2', '2': '1'},
        trainers: {'3': '4', '4': '3'});
    expect(changes.map((s) => s.id), ['21', '22']);
    expect(changes[0].clientId, '2');
    expect(changes[0].companionId, '4');
    expect(changes[1].clientId, '3');
    expect(changes[1].companionId, '3');
    await useCase.apply(changes);
    expect(sessions.updated, changes);
  });
  test('rejects non-permutations before changing sessions', () async {
    final sessions = SessionsFake();
    final useCase = DayPermutationsUseCase(
        sessions: sessions, humans: HumansFake(), workdays: DaysFake());
    await expectLater(
        useCase.prepare(
            dayId: '10',
            participants: {'1': '2', '2': '2'},
            trainers: {'3': '4', '4': '3'}),
        throwsStateError);
    expect(sessions.updated, isNull);
  });
}
