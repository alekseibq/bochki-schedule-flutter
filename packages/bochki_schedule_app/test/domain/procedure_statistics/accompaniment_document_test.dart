import 'dart:io';
import 'package:archive/archive.dart';
import 'package:bochki_schedule_infra/bochki_schedule_infra.dart';
import 'package:bochki_schedule_app/src/data/procedure_statistics/docx_procedure_statistics_exporter.dart';
import 'package:bochki_schedule_app/src/domain/procedure_statistics/save_procedure_statistics_file_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_statistics/open_procedure_statistics_file_use_case.dart';
import 'package:bochki_schedule_app/src/domain/print_schedule/document_opener.dart';
import 'package:bochki_schedule_app/src/domain/assistants/list_assistants_use_case.dart';
import 'package:bochki_schedule_app/src/domain/humans/list_humans_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_kinds/list_procedure_kinds_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_kinds/procedure_kind.dart';
import 'package:bochki_schedule_app/src/domain/procedure_kinds/procedure_kinds_repository.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/list_procedure_sessions_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/list_rich_procedure_sessions_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/procedure_session_raw.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/procedure_sessions_repository.dart';
import 'package:bochki_schedule_app/src/domain/procedure_statistics/build_procedure_statistics_document_use_case.dart';
import 'package:bochki_schedule_app/src/domain/procedure_statistics/procedure_statistics_document.dart';
import 'package:bochki_schedule_app/src/domain/workdays/list_workdays_use_case.dart';
import 'package:bochki_schedule_app/src/domain/workdays/workday.dart';
import 'package:bochki_schedule_app/src/domain/workdays/workdays_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'build_procedure_statistics_table_test.dart' as fixtures;

class Days implements WorkdaysRepository {
  @override
  Future<List<Workday>> list() async =>
      [Workday(id: '5', name: 'День', calendarDate: DateTime(2026, 1, 1))];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class Kinds implements ProcedureKindsRepository {
  @override
  Future<List<ProcedureKind>> list() async => [
        ProcedureKind(
            id: '3',
            name: 'Группа',
            patternId: 'grouped',
            participantBusyTime: 30),
        ProcedureKind(
            id: '4',
            name: 'Скрытая',
            patternId: 'single',
            participantBusyTime: 30,
            includeClientInAccompanimentStatistics: false)
      ];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class Sessions implements ProcedureSessionsRepository {
  @override
  Future<List<ProcedureSessionRaw>> list() async => [
        ProcedureSessionRaw(
            id: '10',
            dayId: '5',
            participantId: '1',
            assistantId: '2',
            procedureKindId: '3',
            startTime: '09:00'),
        ProcedureSessionRaw(
            id: '11',
            dayId: '5',
            participantId: '2',
            assistantId: '2',
            procedureKindId: '3',
            startTime: '09:00'),
        ProcedureSessionRaw(
            id: '12',
            dayId: '5',
            participantId: '1',
            assistantId: '2',
            procedureKindId: '3',
            startTime: '10:00'),
        ProcedureSessionRaw(
            id: '13',
            dayId: '5',
            participantId: '1',
            procedureKindId: '4',
            startTime: '11:00'),
      ];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class RecordingOpener implements DocumentOpener {
  File? opened;
  @override
  Future<void> open(File file) async {
    opened = file;
  }
}

void main() {
  test('builds and writes a DOCX before opening it', () async {
    final directory =
        await Directory.systemTemp.createTemp('accompaniment report ');
    addTearDown(() => directory.delete(recursive: true));
    final people = ListHumansUseCase(fixtures.HumansFake());
    final kinds = ListProcedureKindsUseCase(Kinds());
    final days = ListWorkdaysUseCase(Days());
    final rich = ListRichProcedureSessionsUseCase(
        listProcedureSessionsUseCase: ListProcedureSessionsUseCase(Sessions()),
        listWorkdaysUseCase: days,
        listHumansUseCase: people,
        listProcedureKindsUseCase: kinds,
        listAssistantsUseCase:
            ListAssistantsUseCase(fixtures.AssistantsFake()));
    final builder = BuildProcedureStatisticsDocumentUseCase(
        listWorkdaysUseCase: days,
        listHumansUseCase: people,
        listRichProcedureSessionsUseCase: rich);
    final opener = RecordingOpener();
    final useCase = OpenProcedureStatisticsFileUseCase(
        saveUseCase: SaveProcedureStatisticsFileUseCase(
            buildUseCase: builder,
            exporter: DocxProcedureStatisticsExporter(
                safeFileWriter: const AtomicFileWriter()),
            appDataDirectory: directory),
        documentOpener: opener);
    final file = await useCase.execute();
    expect(opener.opened?.path, file.path);
    expect(await file.exists(), isTrue);
    final archive = ZipDecoder().decodeBytes(await file.readAsBytes());
    expect(archive.files.map((entry) => entry.name),
        contains('word/document.xml'));
  });

  test('filters participation and groups leader assignments by occurrence',
      () async {
    final people = ListHumansUseCase(fixtures.HumansFake());
    final kinds = ListProcedureKindsUseCase(Kinds());
    final days = ListWorkdaysUseCase(Days());
    final rich = ListRichProcedureSessionsUseCase(
        listProcedureSessionsUseCase: ListProcedureSessionsUseCase(Sessions()),
        listWorkdaysUseCase: days,
        listHumansUseCase: people,
        listProcedureKindsUseCase: kinds,
        listAssistantsUseCase:
            ListAssistantsUseCase(fixtures.AssistantsFake()));
    final doc = await BuildProcedureStatisticsDocumentUseCase(
            listWorkdaysUseCase: days,
            listHumansUseCase: people,
            listRichProcedureSessionsUseCase: rich)
        .execute();
    final rows = doc.pages.single.rows;
    final participant = rows
        .firstWhere((r) => r.name == 'Участник')
        .cells
        .first
        .lines
        .whereType<ProcedureStatisticsTextLine>()
        .map((l) => l.text)
        .toList();
    expect(participant, ['Группа', 'Группа']);
    final assistant =
        rows.firstWhere((r) => r.name == 'Сопровождающий').cells.first.lines;
    expect(
        assistant.whereType<ProcedureStatisticsTextLine>().map((l) => l.text),
        ['Группа 1+', 'Группа, Группа']);
    expect(assistant.whereType<ProcedureStatisticsDividerLine>(), hasLength(1));
  });
}
