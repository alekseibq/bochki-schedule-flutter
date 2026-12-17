import 'dart:io';

import 'package:bochki_schedule_app/bochki_schedule_app.dart';
import 'package:bochki_schedule_app/src/data/procedure_sessions/project_document_procedure_sessions_repository.dart';
import 'package:bochki_schedule_app/src/data/project_document/project_document_id_allocator.dart';
import 'package:bochki_schedule_app/src/data/workdays/project_document_workday_copy_repository.dart';
import 'package:bochki_schedule_app/src/data/workdays/project_document_workdays_repository.dart';
import 'package:bochki_schedule_domain/bochki_schedule_domain.dart';
import 'package:bochki_schedule_infra/bochki_schedule_infra.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final day =
      Workday(id: 'new', name: 'Копия', calendarDate: DateTime(2026, 1, 2));
  test('failed batch conversion changes neither repository nor ID sequence',
      () async {
    const doc = ProjectDocument(nextId: 50);
    void changed() => fail('unexpected notification');
    final ids = ProjectDocumentIdAllocator(nextId: 50, onChanged: changed);
    final days = ProjectDocumentWorkdaysRepository(
        initialDocument: doc, idAllocator: ids, onChanged: changed);
    final sessions = ProjectDocumentProcedureSessionsRepository(
        initialDocument: doc, idAllocator: ids, onChanged: changed);
    final writer = ProjectDocumentWorkdayCopyRepository(days, sessions, ids);
    final row = ProcedureSessionRaw(
        id: '9', dayId: '4', procedureKindId: '2', startTime: '10:00');
    expect(
        () => writer
            .createWithSessions(day, [row, row.copyWith(clientId: 'invalid')]),
        throwsFormatException);
    expect(await days.list(), isEmpty);
    expect(await sessions.list(), isEmpty);
    expect(ids.applyToDocument(doc).nextId, 50);
    expect([ids, days, sessions].any((part) => part.isDirty), isFalse);
  });
  test(
      'copy persists independent group rows and incomplete assignments across restart',
      () async {
    final dir = await Directory.systemTemp.createTemp('workday_copy');
    addTearDown(() => dir.delete(recursive: true));
    final store = JsonProjectDocumentRepository(
        projectFile: File('${dir.path}/project.json'),
        safeFileWriter: const AtomicFileWriter());
    Map<String, Object?> row(int id, int? client, int? companion,
            {bool deleted = false}) =>
        {
          'id': id,
          'dayId': 10,
          'procedureKindId': 11,
          'clientId': client,
          'companionId': companion,
          'startTime': '10:00',
          'deleted': deleted,
        };
    await store.save(ProjectDocument(nextId: 50, workdays: const [
      {'id': 10, 'name': 'Источник', 'calendarDate': '2026-01-01'},
    ], procedureKinds: const [
      {
        'id': 11,
        'name': 'Группа',
        'patternId': 'grouped',
        'clientBusyTime': 30,
        'companionBusyTime': 30
      },
    ], procedureSessions: [
      row(21, 1, 3),
      row(22, 2, 3),
      row(23, null, null),
      row(24, 4, 3, deleted: true)
    ]));
    final app = await AppBootstrap.initialize(appDataDirectory: dir);
    final preview = await app.copyWorkdayUseCase.prepare(day, '10');
    expect(preview.count, 3);
    expect(preview.needsConfirmation, isTrue);
    expect((await app.listWorkdaysUseCase.execute()), hasLength(1));
    final created = await app.copyWorkdayUseCase.apply(preview.token);
    expect(created.id, '50');
    await app.shutdown();
    final saved = await store.load();
    expect(saved.nextId, 54);
    expect(saved.workdays, hasLength(2));
    final reloaded = await AppBootstrap.initialize(appDataDirectory: dir);
    addTearDown(reloaded.shutdown);
    final all = await reloaded.listProcedureSessionsUseCase.execute();
    final copies = all.where((s) => s.dayId == '50');
    final source = all.where((s) => s.dayId == '10');
    expect(source.map((s) => s.id), ['21', '22', '23']);
    expect(copies.map((s) => s.id), ['51', '52', '53']);
    Object fields(ProcedureSessionRaw s) =>
        (s.startTime, s.procedureKindId, s.clientId, s.companionId);
    expect(copies.map(fields), source.map(fields));
    expect(copies.map((s) => s.clientId), ['1', '2', null]);
    expect(copies.map((s) => s.companionId), ['3', '3', null]);
    await reloaded.deleteProcedureSessionUseCase.execute('51');
    expect(
        (await reloaded.listProcedureSessionsUseCase.execute())
            .where((s) => s.dayId == '10'),
        hasLength(3));
  });
}
