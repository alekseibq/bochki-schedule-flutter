import '../../domain/procedure_sessions/grouped_procedure_participants.dart';
import '../../domain/procedure_sessions/procedure_session_with_conflicts.dart';

final class ProcedureSessionTableRow {
  const ProcedureSessionTableRow(this.entry, {this.groupNames});

  final ProcedureSessionWithConflicts entry;
  final List<String>? groupNames;
  bool get isSummary => groupNames != null;
}

List<ProcedureSessionTableRow> buildProcedureSessionRows({
  required List<ProcedureSessionWithConflicts> allEntries,
  required List<ProcedureSessionWithConflicts> visibleEntries,
  required bool compressed,
  required String? selectedId,
}) {
  if (!compressed) {
    return visibleEntries.map(ProcedureSessionTableRow.new).toList();
  }

  // Filters determine visibility and order, but summaries cover the whole group.
  final groups = <GroupedProcedureKey, List<ProcedureSessionWithConflicts>>{};
  for (final entry in allEntries) {
    if (entry.rich.procedureKind?.isGrouped == true) {
      final key = GroupedProcedureKey.fromSession(entry.raw);
      (groups[key] ??= []).add(entry);
    }
  }

  final rows = <ProcedureSessionTableRow>[];
  for (final entry in visibleEntries) {
    if (entry.rich.procedureKind?.isGrouped != true) {
      rows.add(ProcedureSessionTableRow(entry));
      continue;
    }
    final group = groups.remove(GroupedProcedureKey.fromSession(entry.raw));
    if (group == null) continue;
    final names = [
      for (final member in group)
        if (member.raw.clientId case final id?)
          member.rich.participant?.name ?? id,
    ]..sort();
    // Keep the selected assignment when switching back to individual rows.
    final representative = group.firstWhere(
      (member) => member.id == selectedId,
      orElse: () => entry,
    );
    rows.add(ProcedureSessionTableRow(
      ProcedureSessionWithConflicts(
        rich: representative.rich,
        conflicts: [for (final member in group) ...member.conflicts],
      ),
      groupNames: names,
    ));
  }
  return rows;
}
