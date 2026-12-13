import '../humans/human.dart';
import '../humans/list_humans_use_case.dart';
import '../procedure_sessions/list_rich_procedure_sessions_use_case.dart';
import '../procedure_sessions/procedure_session_rich.dart';
import '../workdays/list_workdays_use_case.dart';
import '../workdays/workday.dart';
import 'procedure_statistics_document.dart';

final class BuildProcedureStatisticsDocumentUseCase {
  BuildProcedureStatisticsDocumentUseCase({
    required ListWorkdaysUseCase listWorkdaysUseCase,
    required ListHumansUseCase listHumansUseCase,
    required ListRichProcedureSessionsUseCase listRichProcedureSessionsUseCase,
  })  : _listWorkdaysUseCase = listWorkdaysUseCase,
        _listHumansUseCase = listHumansUseCase,
        _listRichProcedureSessionsUseCase = listRichProcedureSessionsUseCase;

  final ListWorkdaysUseCase _listWorkdaysUseCase;
  final ListHumansUseCase _listHumansUseCase;
  final ListRichProcedureSessionsUseCase _listRichProcedureSessionsUseCase;

  Future<ProcedureStatisticsDocument> execute() async {
    final workdays = await _listWorkdaysUseCase.execute();
    final humans = await _listHumansUseCase.execute();
    final sessions = await _listRichProcedureSessionsUseCase.execute();
    final ordered = List<ProcedureSessionRich>.of(sessions)..sort(_compare);
    final participantCounts = <String, int>{};
    final groupedCounts = <String, int>{};
    final cells = <String, List<_ReportEntry>>{};
    final seenGroups = <String>{};
    void add(String key, _ReportEntry entry) =>
        cells.putIfAbsent(key, () => []).add(entry);
    for (final session in ordered) {
      final kind = session.procedureKind;
      if (kind == null) continue;
      final participantId = session.participantId;
      final assistantId = session.assistantId;
      final pattern = kind.patternId;
      final name = kind.shortName;
      if (participantId != null &&
          kind.includeClientInAccompanimentStatistics) {
        final countKey = '$participantId/${kind.id}';
        var number = 0;
        if (pattern == 'single') {
          number = participantCounts.update(countKey, (n) => n + 1,
              ifAbsent: () => 1);
        } else if (pattern == 'grouped') {
          number =
              groupedCounts.update(countKey, (n) => n + 1, ifAbsent: () => 1);
        }
        final assistantName = session.assistant?.shortName ?? 'Не найден';
        final text = switch (pattern) {
          'curated' => '$name - $assistantName',
          'grouped' => '$name $number+',
          _ => '$number $name',
        };
        add('$participantId/${session.dayId}',
            _ReportEntry(session, text, isOwn: true, plainGroup: name));
      }
      if (assistantId != null &&
          kind.includeCompanionInAccompanimentStatistics &&
          (pattern == 'curated' || pattern == 'grouped')) {
        if (pattern == 'grouped' &&
            !seenGroups.add(
                '${session.dayId}/${session.startTime}/${kind.id}/$assistantId'))
          continue;
        add('$assistantId/${session.dayId}',
            _ReportEntry(session, name, isOwn: false));
      }
    }
    final participants = humans.where((item) => item.isParticipant).toList()
      ..sort(_compareHumans);
    final assistants = humans.where((item) => item.isAssistant).toList()
      ..sort(_compareHumans);
    return ProcedureStatisticsDocument(
      fileName: _fileName(workdays),
      pages: [
        for (var offset = 0;
            offset < workdays.length || (offset == 0 && workdays.isEmpty);
            offset += 4)
          () {
            final pageWorkdays = <Workday?>[
              for (var index = 0; index < 4; index++)
                offset + index < workdays.length
                    ? workdays[offset + index]
                    : null
            ];
            return ProcedureStatisticsPage(
              workdays: pageWorkdays,
              rows: [
                for (final human in participants)
                  _row(human, pageWorkdays, cells, isAssistant: false),
                const ProcedureStatisticsRow(name: 'Сопровождающие', cells: []),
                for (final human in assistants)
                  _row(human, pageWorkdays, cells, isAssistant: true),
              ],
            );
          }(),
      ],
    );
  }

  String _fileName(List<Workday> workdays) {
    if (workdays.isEmpty) return 'statistika-po-soprovozhdeniyam.docx';
    String format(DateTime value) =>
        '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
    return 'statistika-po-soprovozhdeniyam-${format(workdays.first.calendarDate)}-${format(workdays.last.calendarDate)}.docx';
  }

  ProcedureStatisticsRow _row(Human human, List<Workday?> workdays,
          Map<String, List<_ReportEntry>> cells,
          {required bool isAssistant}) =>
      ProcedureStatisticsRow(
        name: human.shortName,
        cells: [
          for (final day in workdays)
            _cell(
                day == null
                    ? const []
                    : cells['${human.id}/${day.id}'] ?? const [],
                isAssistant)
        ],
      );

  ProcedureStatisticsCell _cell(List<_ReportEntry> entries, bool isAssistant) {
    final own = entries.where((entry) => entry.isOwn).toList()
      ..sort(_compareEntries);
    final assisted = entries.where((entry) => !entry.isOwn).toList()
      ..sort(_compareEntries);
    return ProcedureStatisticsCell([
      for (final entry in own)
        ProcedureStatisticsTextLine(
            !isAssistant && entry.session.procedureKind?.isGrouped == true
                ? entry.plainGroup!
                : entry.text),
      if (isAssistant && own.isNotEmpty && assisted.isNotEmpty)
        const ProcedureStatisticsDividerLine(),
      if (isAssistant && assisted.isNotEmpty)
        ProcedureStatisticsTextLine(
            assisted.map((entry) => entry.text).join(', ')),
    ]);
  }

  int _compareEntries(_ReportEntry a, _ReportEntry b) {
    int rank(_ReportEntry e) => e.session.procedureKind!.isCurated
        ? 0
        : e.session.procedureKind!.isGrouped
            ? 1
            : 2;
    final type = rank(a).compareTo(rank(b));
    if (type != 0) return type;
    final name = a.session.procedureKind!.name
        .toLowerCase()
        .compareTo(b.session.procedureKind!.name.toLowerCase());
    if (name != 0) return name;
    if (a.isOwn) {
      final companion = (a.session.assistant?.name ?? '')
          .toLowerCase()
          .compareTo((b.session.assistant?.name ?? '').toLowerCase());
      if (companion != 0) return companion;
    }
    final time = a.session.startTime.compareTo(b.session.startTime);
    return time != 0 ? time : a.session.id.compareTo(b.session.id);
  }

  int _compare(ProcedureSessionRich left, ProcedureSessionRich right) {
    final date = (left.day?.calendarDate ?? DateTime(9999))
        .compareTo(right.day?.calendarDate ?? DateTime(9999));
    if (date != 0) return date;
    final time = left.startTime.compareTo(right.startTime);
    return time != 0 ? time : left.id.compareTo(right.id);
  }

  int _compareHumans(Human left, Human right) =>
      left.name.toLowerCase().compareTo(right.name.toLowerCase());
}

final class _ReportEntry {
  const _ReportEntry(this.session, this.text,
      {required this.isOwn, this.plainGroup});
  final ProcedureSessionRich session;
  final String text;
  final bool isOwn;
  final String? plainGroup;
}
