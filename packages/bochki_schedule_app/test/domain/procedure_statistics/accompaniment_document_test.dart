import 'dart:convert';
import 'dart:io';
import 'package:bochki_schedule_app/src/domain/humans/human.dart';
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
  Days(this.count);
  final int count;
  @override
  Future<List<Workday>> list() async => [
        for (var i = 0; i < count; i++)
          Workday(
              id: '${5 + i}',
              name: 'День ${i + 1}',
              calendarDate: DateTime(2026, 1, i + 1)),
      ];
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

class _People extends fixtures.HumansFake {
  _People(this.role);
  final SeminarRole? role;
  @override
  Future<List<Human>> list() async =>
      (await super.list()).where((human) => human.seminarRole == role).toList();
}

BuildProcedureStatisticsDocumentUseCase _builder(
    {int dayCount = 1, fixtures.HumansFake? humans}) {
  final peopleSource = humans ?? fixtures.HumansFake();
  final people = ListHumansUseCase(peopleSource);
  final kinds = ListProcedureKindsUseCase(Kinds());
  final days = ListWorkdaysUseCase(Days(dayCount));
  final rich = ListRichProcedureSessionsUseCase(
      listProcedureSessionsUseCase: ListProcedureSessionsUseCase(Sessions()),
      listWorkdaysUseCase: days,
      listHumansUseCase: people,
      listProcedureKindsUseCase: kinds,
      listAssistantsUseCase: ListAssistantsUseCase(fixtures.AssistantsFake()));
  return BuildProcedureStatisticsDocumentUseCase(
      listWorkdaysUseCase: days,
      listHumansUseCase: people,
      listRichProcedureSessionsUseCase: rich);
}

void main() {
  test('skips absent roles and keeps the remaining role once per period',
      () async {
    for (final role in SeminarRole.values) {
      final doc = await _builder(humans: _People(role)).execute();
      expect(doc.pages.single.role, role);
      expect(doc.pages.single.rows, hasLength(1));
    }
    expect((await _builder(humans: _People(null)).execute()).pages, isEmpty);
  });

  test('builds and writes a DOCX before opening it', () async {
    final directory =
        await Directory.systemTemp.createTemp('accompaniment report ');
    addTearDown(() => directory.delete(recursive: true));
    final builder = _builder(dayCount: 6);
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
    final xml = utf8.decode(archive.findFile('word/document.xml')!.content);
    final sections = xml.split('<w:pageBreakBefore/>');
    expect(sections, hasLength(4));
    for (var i = 0; i < sections.length; i++) {
      final section = sections[i];
      final title = i < 2 ? 'Участники' : 'Сопровождающие';
      final person = i < 2 ? 'Участник' : 'Сопровождающий';
      expect('<w:tbl>'.allMatches(section), hasLength(1));
      expect('<w:tr>'.allMatches(section), hasLength(2));
      expect(
          section,
          stringContainsInOrder([
            '<w:b/>',
            '>$title<',
            '<w:tbl>',
            '>Кто<',
            for (final day in i.isEven ? [1, 2, 3, 4] : [5, 6]) '>День $day<',
            '>$person<',
            '</w:tbl>'
          ]));
    }
    expect(xml, isNot(contains('w:tblHeader')));
  });

  test('filters participation and groups leader assignments by occurrence',
      () async {
    final doc = await _builder().execute();
    expect(doc.pages.map((page) => page.role),
        [SeminarRole.participant, SeminarRole.assistant]);
    final rows = doc.pages.expand((page) => page.rows);
    expect(rows, hasLength(2));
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
