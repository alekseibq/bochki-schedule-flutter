import 'package:bochki_schedule_app/src/domain/workdays/workday.dart';
import 'package:bochki_schedule_app/src/domain/workdays/workdays_validation_exception.dart';
import 'package:bochki_schedule_app/src/features/workdays/ipc_workdays_operations.dart';
import 'package:bochki_schedule_app/src/features/workdays/workdays_operations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('copy preview sends the source and apply sends only its token',
      () async {
    final ops = IpcWorkdaysOperations((method, args) async {
      expect(method, 'directoryMutate');
      final request = args as Map;
      expect(request['directory'], 'workdays');
      if (request['action'] == 'prepareCopy') {
        expect(request['id'], '1');
        expect(request['entry'], {'name': 'Копия', 'date': '2026-01-02'});
        return {
          'ok': true,
          'entry': {
            'token': 5,
            'source': {'id': '1', 'name': 'День', 'date': '2026-01-01'},
            'count': 2,
            'problems': ['10:00 — Конфликт']
          }
        };
      }
      expect(request['action'], 'applyCopy');
      expect(request['entry'], {'token': 5});
      return {
        'ok': true,
        'entry': {'id': '4', 'name': 'Копия', 'date': '2026-01-02'}
      };
    });
    final preview = await ops.prepareCopy(
        Workday(id: 'new', name: 'Копия', calendarDate: DateTime(2026, 1, 2)),
        '1');
    expect(preview.source.name, 'День');
    expect(preview.count, 2);
    expect(preview.problems, ['10:00 — Конфликт']);
    expect((await ops.applyCopy(preview.token)).id, '4');
  });
  test('reads and writes column widths over IPC', () async {
    final calls = <String>[];
    final operations = IpcWorkdaysOperations((method, arguments) async {
      calls.add(method);
      if (method == 'directorySnapshot') {
        expect(arguments, 'workdays');
        return {
          'workdaysColumnWidths': [260, 160, 116, 100, 90]
        };
      }
      expect(method, 'updateWorkdaysColumnWidths');
      expect(arguments, [290.0, 130.0, 116.0, 100.0, 90.0]);
      return null;
    });
    expect(await operations.loadColumnWidths(), [260, 160, 116, 100, 90]);
    await operations.saveColumnWidths([290, 130, 116, 100, 90]);
    expect(calls, ['directorySnapshot', 'updateWorkdaysColumnWidths']);
  });
  test('create returns the persisted workday identity and values', () async {
    final operations = IpcWorkdaysOperations((_, __) async => {
          'ok': true,
          'entry': {'id': '42', 'name': 'День 1', 'date': '2026-01-02'},
        });
    final result = await operations.create(
      Workday(id: 'new', name: ' День 1 ', calendarDate: DateTime(2026, 1, 2)),
    );
    expect(result.id, '42');
    expect(result.name, 'День 1');
    expect(result.calendarDate, DateTime(2026, 1, 2));
  });
  test('validation failures retain the workday message', () async {
    final operations = IpcWorkdaysOperations((_, __) async =>
        {'ok': false, 'validation': true, 'error': 'Дата занята'});
    await expectLater(
      operations.create(
          Workday(id: 'new', name: 'День', calendarDate: DateTime(2026))),
      throwsA(isA<WorkdaysValidationException>()
          .having((error) => error.message, 'message', 'Дата занята')),
    );
  });
  test('preserves the main window error and stack trace', () async {
    final operations = IpcWorkdaysOperations((_, __) async => {
          'ok': false,
          'error': 'StateError: disk failure',
          'stackTrace': 'original main window stack',
        });
    await expectLater(
      operations.update(
          Workday(id: '42', name: 'День', calendarDate: DateTime(2026))),
      throwsA(isA<WorkdaysOperationException>()
          .having(
              (error) => error.message, 'message', 'StateError: disk failure')
          .having((error) => error.remoteStackTrace, 'stack',
              'original main window stack')),
    );
  });
}
