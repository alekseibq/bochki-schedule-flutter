import '../named_directory/named_directory_entry.dart';

import 'procedure_kind_pattern.dart';
import 'procedure_kinds_validation_exception.dart';

final class ProcedureKind {
  ProcedureKind({
    required String id,
    required String patternId,
    required String name,
    String? shortName,
    this.capacity,
    required this.participantBusyTime,
    this.assistantBusyTime,
    this.resourceBusyTime,
    this.useCapacityRestriction = true,
    this.useForPairCount = true,
    this.countInTotal = true,
    this.includeClientInAccompanimentStatistics = true,
    this.includeCompanionInAccompanimentStatistics = true,
  })  : id = NamedDirectoryEntry.normalizeId(id),
        patternId = patternId.trim(),
        name = NamedDirectoryEntry.normalizeName(name),
        shortName = _normalizeShortName(shortName, name) {
    if (this.id.isEmpty) {
      throw const ProcedureKindsValidationException(
        'Идентификатор вида процедуры не должен быть пустым.',
      );
    }
    if (ProcedureKindPatterns.tryById(this.patternId) == null) {
      throw const ProcedureKindsValidationException(
        'Выберите тип процедуры.',
      );
    }
    if (this.name.isEmpty) {
      throw const ProcedureKindsValidationException(
        'Введите название процедуры.',
      );
    }
  }

  final String id;
  final String patternId;
  final String name;
  final String shortName;
  final int? capacity;
  final int participantBusyTime;
  final int? assistantBusyTime;
  final int? resourceBusyTime;
  final bool useCapacityRestriction;
  final bool useForPairCount;
  final bool countInTotal;
  final bool includeClientInAccompanimentStatistics;
  final bool includeCompanionInAccompanimentStatistics;

  ProcedureKindPattern get pattern => ProcedureKindPatterns.tryById(patternId)!;

  bool get isCurated => patternId == ProcedureKindPatterns.curated.patternId;

  bool get isGrouped => patternId == ProcedureKindPatterns.grouped.patternId;

  bool get requiresAssistant => isCurated || isGrouped;

  bool get usesAssistant => requiresAssistant;

  static String normalizeName(String value) {
    return NamedDirectoryEntry.normalizeName(value);
  }

  static String _normalizeShortName(String? value, String name) {
    final normalized = NamedDirectoryEntry.normalizeName(value ?? '');
    return normalized.isEmpty ? name : normalized;
  }

  static String sortKeyForName(String value) {
    return NamedDirectoryEntry.sortKeyForName(value);
  }

  ProcedureKind sanitizedForPersistence() {
    if (isCurated) {
      return this;
    }

    if (isGrouped) {
      return copyWith(
        assistantBusyTime: participantBusyTime,
      );
    }

    return copyWith(
      clearAssistantBusyTime: true,
    );
  }

  ProcedureKind copyWith({
    String? id,
    String? patternId,
    String? name,
    String? shortName,
    int? capacity,
    bool? useCapacityRestriction,
    bool? useForPairCount,
    bool? countInTotal,
    bool? includeClientInAccompanimentStatistics,
    bool? includeCompanionInAccompanimentStatistics,
    int? participantBusyTime,
    int? assistantBusyTime,
    bool clearAssistantBusyTime = false,
    int? resourceBusyTime,
    bool clearResourceBusyTime = false,
  }) {
    return ProcedureKind(
      id: id ?? this.id,
      patternId: patternId ?? this.patternId,
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      capacity: capacity ?? this.capacity,
      useCapacityRestriction:
          useCapacityRestriction ?? this.useCapacityRestriction,
      useForPairCount: useForPairCount ?? this.useForPairCount,
      countInTotal: countInTotal ?? this.countInTotal,
      includeClientInAccompanimentStatistics:
          includeClientInAccompanimentStatistics ??
              this.includeClientInAccompanimentStatistics,
      includeCompanionInAccompanimentStatistics:
          includeCompanionInAccompanimentStatistics ??
              this.includeCompanionInAccompanimentStatistics,
      participantBusyTime: participantBusyTime ?? this.participantBusyTime,
      assistantBusyTime: clearAssistantBusyTime
          ? null
          : assistantBusyTime ?? this.assistantBusyTime,
      resourceBusyTime: clearResourceBusyTime
          ? null
          : resourceBusyTime ?? this.resourceBusyTime,
    );
  }
}
