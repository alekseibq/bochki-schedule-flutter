import '../../domain/procedure_sessions/procedure_session_raw.dart';
import '../../domain/workdays/create_workday_from_source_use_case.dart';
import '../../domain/workdays/workday.dart';
import '../procedure_sessions/procedure_session_dto.dart';
import '../procedure_sessions/project_document_procedure_sessions_repository.dart';
import '../project_document/project_document_id_allocator.dart';
import 'project_document_workdays_repository.dart';
import 'workday_dto.dart';

final class ProjectDocumentWorkdayCopyRepository
    implements WorkdayCopyRepository {
  ProjectDocumentWorkdayCopyRepository(this.days, this.sessions, this.ids);

  final ProjectDocumentWorkdaysRepository days;
  final ProjectDocumentProcedureSessionsRepository sessions;
  final ProjectDocumentIdAllocator ids;

  @override
  Workday createWithSessions(Workday day, List<ProcedureSessionRaw> rows) {
    // Stage all conversions before changing either collection or consuming IDs.
    return ids.allocateBatch((nextId) {
      final created = day.copyWith(id: nextId().toString());
      final entry = WorkdayDto.fromDomain(created, deleted: false);
      final copies = [
        for (final row in rows)
          ProcedureSessionDto.fromDomain(
              row.copyWith(id: nextId().toString(), dayId: created.id),
              deleted: false),
      ];
      // One synchronous commit. Notify the coordinator only after both parts
      // and the shared sequence reflect the complete batch.
      days.appendPrepared(entry);
      sessions.appendPrepared(copies);
      return created;
    });
  }
}
