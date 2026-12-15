import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:bochki_schedule_app/src/app_bootstrap.dart';
import 'package:bochki_schedule_app/src/domain/workdays/workday.dart';
import 'package:bochki_schedule_app/src/domain/procedure_kinds/procedure_kind.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/procedure_session_raw.dart';
import 'package:bochki_schedule_app/src/features/day_permutations/day_permutations_operations.dart';

void main() {
  test('direct adapter persists one prepared batch and rejects stale drafts',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('day-permutations-');
    final services = await AppBootstrap.initialize(appDataDirectory: directory);
    try {
      final day = await services.createWorkdayUseCase.execute(Workday(
          id: 'draft', name: 'День', calendarDate: DateTime(2026, 1, 1)));
      final first = await services.createParticipantUseCase.execute('Анна');
      final second = await services.createParticipantUseCase.execute('Борис');
      final kind = await services.createProcedureKindUseCase.execute(
          ProcedureKind(
              id: 'draft',
              patternId: 'single',
              name: 'Баня',
              useCapacityRestriction: false,
              participantBusyTime: 30));
      await services.createProcedureSessionUseCase.execute(ProcedureSessionRaw(
          id: 'draft',
          dayId: day.id,
          clientId: first.id,
          startTime: '10:00',
          procedureKindId: kind.id));
      final adapter = DirectDayPermutationsOperations(services);
      final snapshot = await adapter.load(day.id);
      expect(snapshot.humans.length, 2);
      expect(
          await adapter
              .preview(day.id, {first.id: second.id, second.id: first.id}, {}),
          isEmpty);
      final third = await services.createParticipantUseCase.execute('Вера');
      await expectLater(adapter.apply(), throwsStateError);
      expect(
          (await services.listProcedureSessionsUseCase.execute())
              .single
              .clientId,
          first.id);
      expect(
          await adapter.preview(
              day.id,
              {first.id: second.id, second.id: first.id, third.id: third.id},
              {}),
          isEmpty);
      await adapter.apply();
      await adapter.flush();
      expect(
          (await services.listProcedureSessionsUseCase.execute())
              .single
              .clientId,
          second.id);
      await expectLater(adapter.apply(), throwsStateError);
      await services.shutdown();
      final reloaded =
          await AppBootstrap.initialize(appDataDirectory: directory);
      expect(
          (await reloaded.listProcedureSessionsUseCase.execute())
              .single
              .clientId,
          second.id);
      await reloaded.shutdown();
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('IPC adapter transports both tables and separate apply and flush calls',
      () async {
    final calls = <String>[];
    final ipc = IpcDayPermutationsOperations((method, arguments) async {
      calls.add(method);
      switch (method) {
        case 'dayPermutationsLoad':
          return {
            'dayName': 'День',
            'humans': [
              {'id': '1', 'name': 'Анна', 'isAssistant': false}
            ],
            'widths': [70, 200, 200]
          };
        case 'dayPermutationsPreview':
          expect((arguments as Map)['participants'], {'1': '1'});
          expect(arguments['trainers'], isEmpty);
          return ['конфликт'];
        default:
          return null;
      }
    });
    expect((await ipc.load('10')).humans.single.name, 'Анна');
    expect(await ipc.preview('10', {'1': '1'}, {}), ['конфликт']);
    await ipc.apply();
    await ipc.flush();
    await ipc.saveWidths([70, 200, 200]);
    expect(calls, [
      'dayPermutationsLoad',
      'dayPermutationsPreview',
      'dayPermutationsApply',
      'dayPermutationsFlush',
      'dayPermutationsWidths'
    ]);
  });
}
