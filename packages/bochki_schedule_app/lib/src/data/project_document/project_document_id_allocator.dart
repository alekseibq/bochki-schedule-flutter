import 'package:bochki_schedule_domain/bochki_schedule_domain.dart';

import 'project_document_sync_part.dart';

final class ProjectDocumentIdAllocator
    with DirtyTrackingProjectDocumentSyncPart
    implements ProjectDocumentSyncPart {
  ProjectDocumentIdAllocator({
    required int nextId,
    required void Function() onChanged,
  })  : _generator = SequentialIdGenerator(startAt: nextId),
        _onChanged = onChanged;

  SequentialIdGenerator _generator;
  final void Function() _onChanged;

  int nextId() {
    final nextId = _generator.nextId();
    markChanged();
    _onChanged();
    return nextId;
  }

  /// Stage IDs for a synchronous batch. Failed preparation consumes no IDs.
  T allocateBatch<T>(T Function(int Function() nextId) commit) {
    final staged = SequentialIdGenerator(startAt: _generator.currentValue + 1);
    final result = commit(staged.nextId);
    _generator = staged;
    markChanged();
    _onChanged();
    return result;
  }

  @override
  ProjectDocument applyToDocument(ProjectDocument document) {
    return document.copyWith(nextId: _generator.currentValue + 1);
  }
}
