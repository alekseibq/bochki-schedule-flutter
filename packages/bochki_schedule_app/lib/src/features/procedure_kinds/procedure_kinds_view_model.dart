import 'package:flutter/foundation.dart';

import '../../domain/procedure_kinds/procedure_kind.dart';
import '../../domain/procedure_kinds/procedure_kind_in_use_exception.dart';
import '../../domain/procedure_kinds/procedure_kinds_validation_exception.dart';
import 'procedure_kinds_operations.dart';

final class ProcedureKindsViewModel extends ChangeNotifier {
  ProcedureKindsViewModel({
    required ProcedureKindsOperations operations,
  }) : _operations = operations;

  final ProcedureKindsOperations _operations;

  List<ProcedureKind> _procedureKinds = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _loadErrorMessage;
  String? _formErrorMessage;
  String? _actionErrorMessage;

  List<ProcedureKind> get procedureKinds => _procedureKinds;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get loadErrorMessage => _loadErrorMessage;
  String? get formErrorMessage => _formErrorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  Future<void> loadProcedureKinds() async {
    _isLoading = true;
    _loadErrorMessage = null;
    notifyListeners();

    try {
      _procedureKinds = await _operations.list();
    } catch (_) {
      _loadErrorMessage = 'Не удалось загрузить процедуры.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearFormError() {
    if (_formErrorMessage == null) {
      return;
    }
    _formErrorMessage = null;
    notifyListeners();
  }

  void clearActionError() {
    _actionErrorMessage = null;
  }

  Future<ProcedureKind?> createProcedureKind({
    required String patternId,
    required String rawName,
    String? rawShortName,
    String? rawCapacity,
    bool useCapacityRestriction = true,
    bool useForPairCount = true,
    bool includeClientInAccompanimentStatistics = true,
    bool includeCompanionInAccompanimentStatistics = true,
    bool countInTotal = true,
    required String rawParticipantBusyTime,
    String? rawAssistantBusyTime,
    String? rawResourceBusyTime,
  }) {
    return _runFormCommand(() async {
      final createdProcedureKind = await _operations.create(
        _buildProcedureKind(
          id: 'new',
          patternId: patternId,
          rawName: rawName,
          rawShortName: rawShortName,
          rawCapacity: rawCapacity,
          useCapacityRestriction: useCapacityRestriction,
          useForPairCount: useForPairCount,
          includeClientInAccompanimentStatistics:
              includeClientInAccompanimentStatistics,
          includeCompanionInAccompanimentStatistics:
              includeCompanionInAccompanimentStatistics,
          countInTotal: countInTotal,
          rawParticipantBusyTime: rawParticipantBusyTime,
          rawAssistantBusyTime: rawAssistantBusyTime,
          rawResourceBusyTime: rawResourceBusyTime,
        ),
      );
      _procedureKinds = _sortEntries([
        ..._procedureKinds,
        createdProcedureKind,
      ]);
      return createdProcedureKind;
    });
  }

  Future<ProcedureKind?> updateProcedureKind({
    required String procedureKindId,
    required String patternId,
    required String rawName,
    String? rawShortName,
    String? rawCapacity,
    bool useCapacityRestriction = true,
    bool useForPairCount = true,
    bool includeClientInAccompanimentStatistics = true,
    bool includeCompanionInAccompanimentStatistics = true,
    bool countInTotal = true,
    required String rawParticipantBusyTime,
    String? rawAssistantBusyTime,
    String? rawResourceBusyTime,
  }) {
    return _runFormCommand(() async {
      final updatedProcedureKind = await _operations.update(
        _buildProcedureKind(
          id: procedureKindId,
          patternId: patternId,
          rawName: rawName,
          rawShortName: rawShortName,
          rawCapacity: rawCapacity,
          useCapacityRestriction: useCapacityRestriction,
          useForPairCount: useForPairCount,
          includeClientInAccompanimentStatistics:
              includeClientInAccompanimentStatistics,
          includeCompanionInAccompanimentStatistics:
              includeCompanionInAccompanimentStatistics,
          countInTotal: countInTotal,
          rawParticipantBusyTime: rawParticipantBusyTime,
          rawAssistantBusyTime: rawAssistantBusyTime,
          rawResourceBusyTime: rawResourceBusyTime,
        ),
      );
      _procedureKinds = _sortEntries(
        _procedureKinds
            .map(
              (procedureKind) => procedureKind.id == updatedProcedureKind.id
                  ? updatedProcedureKind
                  : procedureKind,
            )
            .toList(growable: false),
      );
      return updatedProcedureKind;
    });
  }

  Future<int> countReferences(String procedureKindId) {
    return _operations.countReferences(procedureKindId);
  }

  Future<ProcedureKindDeleteResult> deleteProcedureKind(
      String procedureKindId) async {
    _actionErrorMessage = null;
    _isSaving = true;
    notifyListeners();

    try {
      await _operations.delete(procedureKindId);
      _procedureKinds = _procedureKinds
          .where((procedureKind) => procedureKind.id != procedureKindId)
          .toList(growable: false);
      return const ProcedureKindDeleted();
    } on ProcedureKindInUseException catch (error) {
      return ProcedureKindDeletionBlocked(error.referencesCount);
    } on ProcedureKindsValidationException catch (error) {
      _actionErrorMessage = error.message;
      return const ProcedureKindDeletionFailed();
    } catch (_) {
      _actionErrorMessage = 'Не удалось удалить процедуру.';
      return const ProcedureKindDeletionFailed();
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<ProcedureKind?> _runFormCommand(
    Future<ProcedureKind> Function() action,
  ) async {
    _formErrorMessage = null;
    _actionErrorMessage = null;
    _isSaving = true;
    notifyListeners();

    try {
      return await action();
    } on ProcedureKindsValidationException catch (error) {
      _formErrorMessage = error.message;
      return null;
    } catch (_) {
      _actionErrorMessage = 'Не удалось сохранить изменения.';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  ProcedureKind _buildProcedureKind({
    required String id,
    required String patternId,
    required String rawName,
    required String? rawShortName,
    required String? rawCapacity,
    required bool useCapacityRestriction,
    required bool useForPairCount,
    required bool includeClientInAccompanimentStatistics,
    required bool includeCompanionInAccompanimentStatistics,
    required bool countInTotal,
    required String rawParticipantBusyTime,
    required String? rawAssistantBusyTime,
    required String? rawResourceBusyTime,
  }) {
    return ProcedureKind(
      id: id,
      patternId: patternId,
      name: rawName,
      shortName: rawShortName ?? rawName,
      capacity: _parseOptionalInt(rawCapacity),
      useCapacityRestriction: useCapacityRestriction,
      useForPairCount: useForPairCount,
      includeClientInAccompanimentStatistics:
          includeClientInAccompanimentStatistics,
      includeCompanionInAccompanimentStatistics:
          includeCompanionInAccompanimentStatistics,
      countInTotal: countInTotal,
      participantBusyTime: _parseRequiredInt(
        rawParticipantBusyTime,
        emptyMessage: 'Укажите время участника.',
      ),
      assistantBusyTime: _parseOptionalInt(rawAssistantBusyTime),
      resourceBusyTime: _parseOptionalInt(rawResourceBusyTime),
    );
  }

  int _parseRequiredInt(String rawValue, {required String emptyMessage}) {
    final normalizedValue = rawValue.trim();
    if (normalizedValue.isEmpty) {
      throw ProcedureKindsValidationException(emptyMessage);
    }
    final parsedValue = int.tryParse(normalizedValue);
    if (parsedValue == null) {
      throw ProcedureKindsValidationException(emptyMessage);
    }
    return parsedValue;
  }

  int? _parseOptionalInt(String? rawValue) {
    if (rawValue == null) {
      return null;
    }
    final normalizedValue = rawValue.trim();
    if (normalizedValue.isEmpty) {
      return null;
    }
    return int.tryParse(normalizedValue);
  }

  List<ProcedureKind> _sortEntries(List<ProcedureKind> procedureKinds) {
    final sortedProcedureKinds = [...procedureKinds];
    sortedProcedureKinds.sort(
      (left, right) => ProcedureKind.sortKeyForName(left.name)
          .compareTo(ProcedureKind.sortKeyForName(right.name)),
    );
    return List<ProcedureKind>.unmodifiable(sortedProcedureKinds);
  }
}

sealed class ProcedureKindDeleteResult {
  const ProcedureKindDeleteResult();
}

final class ProcedureKindDeleted extends ProcedureKindDeleteResult {
  const ProcedureKindDeleted();
}

final class ProcedureKindDeletionBlocked extends ProcedureKindDeleteResult {
  const ProcedureKindDeletionBlocked(this.referencesCount);

  final int referencesCount;
}

final class ProcedureKindDeletionFailed extends ProcedureKindDeleteResult {
  const ProcedureKindDeletionFailed();
}
