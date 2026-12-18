import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:bochki_schedule_domain/bochki_schedule_domain.dart';
import 'package:bochki_schedule_infra/bochki_schedule_infra.dart';

import '../../domain/assistants/assistant.dart';
import '../../domain/assistants/list_assistants_use_case.dart';
import '../../domain/humans/human.dart';
import '../../domain/humans/list_humans_use_case.dart';
import '../../domain/procedure_kinds/list_procedure_kinds_use_case.dart';
import '../../domain/procedure_kinds/procedure_kind.dart';
import '../../domain/program_settings/get_program_settings_use_case.dart';
import '../../domain/procedure_sessions/create_procedure_session_use_case.dart';
import '../../domain/procedure_sessions/delete_procedure_session_use_case.dart';
import '../../domain/procedure_sessions/list_procedure_sessions_with_conflicts_use_case.dart';
import '../../domain/procedure_sessions/procedure_session_conflict_calculator.dart';
import '../../domain/procedure_sessions/procedure_session_conflict_message_formatter.dart';
import '../../domain/procedure_sessions/procedure_session_raw.dart';
import '../../domain/procedure_sessions/procedure_session_rich_factory.dart';
import '../../domain/procedure_sessions/procedure_session_schedule_projection.dart';
import '../../domain/procedure_sessions/procedure_session_tooltip_builder.dart';
import '../../domain/procedure_sessions/procedure_session_with_conflicts.dart';
import '../../domain/procedure_sessions/procedure_sessions_validation_exception.dart';
import '../../domain/procedure_sessions/schedule_conflict.dart';
import '../../domain/procedure_sessions/schedule_conflict_target.dart';
import '../../domain/procedure_sessions/update_procedure_session_use_case.dart';
import '../../domain/workdays/list_workdays_use_case.dart';
import '../../domain/workdays/workday.dart';

import 'procedure_session_submit_result.dart';
import 'procedure_session_table_row.dart';

final class ProcedureSessionsViewModel extends ChangeNotifier {
  static const String draftConflictSessionId = '__draft_procedure_session__';

  ProcedureSessionsViewModel({
    required ListProcedureSessionsWithConflictsUseCase
        listProcedureSessionsWithConflictsUseCase,
    required CreateProcedureSessionUseCase createProcedureSessionUseCase,
    required UpdateProcedureSessionUseCase updateProcedureSessionUseCase,
    required DeleteProcedureSessionUseCase deleteProcedureSessionUseCase,
    required ListWorkdaysUseCase listWorkdaysUseCase,
    required ListHumansUseCase listHumansUseCase,
    required ListProcedureKindsUseCase listProcedureKindsUseCase,
    required ListAssistantsUseCase listAssistantsUseCase,
    required GetProgramSettingsUseCase getProgramSettingsUseCase,
    required AppLogger logger,
    ProcedureSessionConflictCalculator? conflictCalculator,
    ProcedureSessionConflictMessageFormatter? conflictMessageFormatter,
    ProcedureSessionRichFactory? richFactory,
  })  : _listProcedureSessionsWithConflictsUseCase =
            listProcedureSessionsWithConflictsUseCase,
        _createProcedureSessionUseCase = createProcedureSessionUseCase,
        _updateProcedureSessionUseCase = updateProcedureSessionUseCase,
        _deleteProcedureSessionUseCase = deleteProcedureSessionUseCase,
        _listWorkdaysUseCase = listWorkdaysUseCase,
        _listHumansUseCase = listHumansUseCase,
        _listProcedureKindsUseCase = listProcedureKindsUseCase,
        _listAssistantsUseCase = listAssistantsUseCase,
        _getProgramSettingsUseCase = getProgramSettingsUseCase,
        _logger = logger,
        _conflictCalculator =
            conflictCalculator ?? const ProcedureSessionConflictCalculator(),
        _conflictMessageFormatter = conflictMessageFormatter ??
            const ProcedureSessionConflictMessageFormatter(),
        _richFactory = richFactory ?? const ProcedureSessionRichFactory();

  final ListProcedureSessionsWithConflictsUseCase
      _listProcedureSessionsWithConflictsUseCase;
  final CreateProcedureSessionUseCase _createProcedureSessionUseCase;
  final UpdateProcedureSessionUseCase _updateProcedureSessionUseCase;
  final DeleteProcedureSessionUseCase _deleteProcedureSessionUseCase;
  final ListWorkdaysUseCase _listWorkdaysUseCase;
  final ListHumansUseCase _listHumansUseCase;
  final ListProcedureKindsUseCase _listProcedureKindsUseCase;
  final ListAssistantsUseCase _listAssistantsUseCase;
  final GetProgramSettingsUseCase _getProgramSettingsUseCase;
  final AppLogger _logger;
  final ProcedureSessionConflictCalculator _conflictCalculator;
  final ProcedureSessionConflictMessageFormatter _conflictMessageFormatter;
  final ProcedureSessionRichFactory _richFactory;
  late final ProcedureSessionScheduleProjection _scheduleProjection =
      ProcedureSessionScheduleProjection(
    conflictCalculator: _conflictCalculator,
    richFactory: _richFactory,
  );
  static const _mainTableTooltipBuilder = ProcedureSessionTooltipBuilder();

  List<ProcedureSessionWithConflicts> _allEntries = const [];
  List<Workday> _workdays = const [];
  List<Human> _participants = const [];
  List<Human> _humans = const [];
  List<ProcedureKind> _procedureKinds = const [];
  List<Assistant> _assistants = const [];
  ProgramSettings _programSettings = ProgramSettings.defaults;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _loadErrorMessage;
  String? _actionErrorMessage;
  String? _selectedEntryId;
  String? _selectedDayId;
  String? _selectedProcedureKindId;
  String? _selectedParticipantId;
  bool _showConflictsOnly = false;
  bool _isCompressed = false;
  ProcedureSessionRaw? _lastSavedProcedureSession;
  int _nextSaveOperationId = 1;

  List<ProcedureSessionWithConflicts> get entries => _applyFilters(_allEntries);
  List<ProcedureSessionRaw> get allProcedureSessions =>
      List.unmodifiable(_allEntries.map((entry) => entry.raw));
  List<Workday> get workdays => _workdays;
  List<Human> get participants => _participants;
  List<Human> get humans => _humans;
  List<ProcedureKind> get procedureKinds => _procedureKinds;
  List<Assistant> get assistants => _assistants;
  ProgramSettings get programSettings => _programSettings;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get loadErrorMessage => _loadErrorMessage;
  String? get actionErrorMessage => _actionErrorMessage;
  String? get selectedEntryId => _selectedEntryId;
  String? get selectedDayId => _selectedDayId;
  String? get selectedProcedureKindId => _selectedProcedureKindId;
  String? get selectedParticipantId => _selectedParticipantId;
  bool get isCompressed => _isCompressed;
  List<ProcedureSessionTableRow> get tableRows => buildProcedureSessionRows(
        allEntries: _allEntries,
        visibleEntries: entries,
        compressed: _isCompressed,
        selectedId: _selectedEntryId,
      );

  void setCompressed(bool value) {
    if (_isCompressed == value) return;
    _isCompressed = value;
    notifyListeners();
  }

  bool get showConflictsOnly => _showConflictsOnly;

  ProcedureSessionTooltipData personScheduleTooltip({
    required String humanId,
    required String? humanName,
    required String dayId,
    required String currentSessionId,
  }) {
    final currentSession = allProcedureSessions
        .where((session) => session.id == currentSessionId)
        .firstOrNull;
    return _mainTableTooltipBuilder.personSchedule(
      humanId: humanId,
      humanName: humanName ?? 'имя не определено',
      dayId: dayId,
      currentSessionId: currentSessionId,
      accentParticipantId: currentSession?.participantId,
      accentAssistantId: currentSession?.assistantId,
      savedSessions: allProcedureSessions,
      workdays: _workdays,
      humans: _humans,
      procedureKinds: _procedureKinds,
      assistants: _assistants,
      programSettings: _programSettings,
    );
  }

  List<String> conflictMessagesFor(
    ProcedureSessionWithConflicts entry,
    ScheduleConflictTarget target,
  ) =>
      _formatConflictMessages(
        entry.conflicts
            .where((conflict) => conflict.targets.contains(target))
            .toList(growable: false),
      ).toSet().toList(growable: false);

  Future<void> load() async {
    _isLoading = true;
    _loadErrorMessage = null;
    notifyListeners();

    try {
      _programSettings = await _getProgramSettingsUseCase.execute();
      _workdays = await _listWorkdaysUseCase.execute();
      _humans = await _listHumansUseCase.execute();
      _participants =
          _humans.where((human) => human.isParticipant).toList(growable: false);
      _procedureKinds = await _listProcedureKindsUseCase.execute();
      _assistants = await _listAssistantsUseCase.execute();
      _allEntries = await _listProcedureSessionsWithConflictsUseCase.execute();
      _syncSelection();
    } catch (_) {
      _loadErrorMessage = 'Не удалось загрузить назначенные процедуры.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearActionError() {
    _actionErrorMessage = null;
  }

  void selectEntry(String? entryId) {
    if (_selectedEntryId == entryId) {
      return;
    }
    _selectedEntryId = entryId;
    notifyListeners();
  }

  void setDayFilter(String? dayId) {
    _selectedDayId = dayId;
    _syncSelection();
    notifyListeners();
  }

  void setProcedureKindFilter(String? procedureKindId) {
    _selectedProcedureKindId = procedureKindId;
    _syncSelection();
    notifyListeners();
  }

  void setParticipantFilter(String? participantId) {
    _selectedParticipantId = participantId;
    _syncSelection();
    notifyListeners();
  }

  void setShowConflictsOnly(bool value) {
    if (_showConflictsOnly == value) {
      return;
    }
    _showConflictsOnly = value;
    _syncSelection();
    notifyListeners();
  }

  Future<bool> createProcedureSession(
      ProcedureSessionRaw procedureSession) async {
    final result = await submitProcedureSession(
      procedureSession,
      allowConflicts: true,
    );
    return result.didSave;
  }

  Future<bool> updateProcedureSession(
      ProcedureSessionRaw procedureSession) async {
    final result = await submitProcedureSession(
      procedureSession,
      allowConflicts: true,
    );
    return result.didSave;
  }

  Future<bool> deleteProcedureSession(String procedureSessionId) async {
    return _runMutation(() async {
      await _deleteProcedureSessionUseCase.execute(procedureSessionId);
      await _reloadEntries();
      if (_selectedEntryId == procedureSessionId) {
        _selectedEntryId = null;
      }
    });
  }

  ProcedureSessionRaw createDraft() {
    final lastSavedProcedureSession = _lastSavedProcedureSession;
    if (lastSavedProcedureSession != null) {
      return lastSavedProcedureSession.copyWith(id: 'draft');
    }

    final firstProcedureKind =
        _procedureKinds.isEmpty ? null : _procedureKinds.first;
    return ProcedureSessionRaw(
      id: 'draft',
      dayId: _workdays.isEmpty ? 'missing-day' : _workdays.first.id,
      participantId: _humans.isEmpty ? 'missing-participant' : _humans.first.id,
      startTime:
          '${_programSettings.minimumTime.hour.toString().padLeft(2, '0')}:00',
      procedureKindId: firstProcedureKind == null
          ? 'missing-procedure'
          : firstProcedureKind.id,
      assistantId: firstProcedureKind != null &&
              firstProcedureKind.requiresAssistant &&
              _assistants.isNotEmpty
          ? _assistants.first.id
          : null,
    );
  }

  Future<void> _reloadEntries() async {
    _programSettings = await _getProgramSettingsUseCase.execute();
    _allEntries = await _listProcedureSessionsWithConflictsUseCase.execute();
    _workdays = await _listWorkdaysUseCase.execute();
    _humans = await _listHumansUseCase.execute();
    _participants =
        _humans.where((human) => human.isParticipant).toList(growable: false);
    _procedureKinds = await _listProcedureKindsUseCase.execute();
    _assistants = await _listAssistantsUseCase.execute();
    _syncSelection();
  }

  Future<bool> _runMutation(Future<void> Function() action) async {
    _actionErrorMessage = null;
    _isSaving = true;
    notifyListeners();

    try {
      await action();
      return true;
    } on ProcedureSessionsValidationException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Не удалось сохранить назначенную процедуру.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<ProcedureSessionSubmitResult> submitProcedureSession(
    ProcedureSessionRaw procedureSession, {
    required bool allowConflicts,
  }) async {
    final operationId = _nextSaveOperationId++;
    _actionErrorMessage = null;
    _isSaving = true;
    notifyListeners();

    try {
      await _logInfo(
        operationId,
        'Save requested. mode=${procedureSession.id == 'draft' ? 'create' : 'update'} '
        'sessionId=${procedureSession.id} dayId=${procedureSession.dayId} '
        'participantId=${procedureSession.participantId} '
        'procedureKindId=${procedureSession.procedureKindId} '
        'assistantAssigned=${procedureSession.assistantId != null} '
        'startTime=${procedureSession.startTime} allowConflicts=$allowConflicts.',
      );
      final candidateId = procedureSession.id == 'draft'
          ? draftConflictSessionId
          : procedureSession.id;
      await _logInfo(operationId, 'Building projected schedule.');
      final projectedEntries =
          _buildProjectedEntries(procedureSession, candidateId: candidateId);
      final projectedConflicts = projectedEntries
          .where((entry) => entry.id == candidateId)
          .expand((entry) => entry.conflicts)
          .toList(growable: false);
      if (projectedConflicts.isNotEmpty && !allowConflicts) {
        await _logInfo(
          operationId,
          'Conflicts require confirmation. count=${projectedConflicts.length}.',
        );
        return ProcedureSessionSubmitResult.conflicts(
          _formatConflictMessages(projectedConflicts),
        );
      }

      if (procedureSession.id == 'draft') {
        await _logInfo(operationId, 'Creating procedure session via use case.');
        final created = await _createProcedureSessionUseCase.execute(
          procedureSession,
        );
        await _logInfo(
            operationId, 'Procedure session created. id=${created.id}.');
        await _logInfo(operationId, 'Reloading main list data.');
        await _reloadEntries();
        _selectedEntryId = created.id;
        _lastSavedProcedureSession = created;
      } else {
        await _logInfo(operationId, 'Updating procedure session via use case.');
        final updated = await _updateProcedureSessionUseCase.execute(
          procedureSession,
        );
        await _reloadEntries();
        _selectedEntryId = procedureSession.id;
        _lastSavedProcedureSession = updated;
      }
      await _logInfo(
        operationId,
        'Main list data reloaded and selection assigned. '
        'selectedEntryId=$_selectedEntryId.',
      );
      return ProcedureSessionSubmitResult.saved(operationId);
    } on ProcedureSessionsValidationException catch (error) {
      _actionErrorMessage = error.message;
      await _logInfo(operationId, 'Validation rejected save: ${error.message}');
      return ProcedureSessionSubmitResult.error(error.message);
    } catch (error, stackTrace) {
      _actionErrorMessage = 'Не удалось сохранить назначенную процедуру.';
      await _logErrorAndPreserveOriginal(
        operationId,
        'Unexpected procedure-session save failure.',
        error,
        stackTrace,
      );
      Error.throwWithStackTrace(error, stackTrace);
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> logRenderedSave(int operationId) => _logInfo(
        operationId,
        'Updated main list has been rendered with selectedEntryId=$_selectedEntryId.',
      );

  Future<void> _logInfo(int operationId, String message) async {
    try {
      await _logger.info('[procedure-session-save#$operationId] $message');
    } catch (error, stackTrace) {
      stderr.writeln(
        '[procedure-session-save#$operationId] Failed to write diagnostic log: '
        '$error\n$stackTrace',
      );
    }
  }

  Future<void> _logErrorAndPreserveOriginal(
    int operationId,
    String message,
    Object error,
    StackTrace stackTrace,
  ) async {
    try {
      await _logger.error(
        '[procedure-session-save#$operationId] $message',
        error: error,
        stackTrace: stackTrace,
      );
    } catch (loggingError, loggingStackTrace) {
      stderr.writeln(
        '[procedure-session-save#$operationId] Failed to write error log: '
        '$loggingError\n$loggingStackTrace',
      );
    }
  }

  List<ProcedureSessionWithConflicts> _applyFilters(
    List<ProcedureSessionWithConflicts> entries,
  ) {
    return entries.where((entry) {
      if (_showConflictsOnly && !entry.hasConflicts) {
        return false;
      }
      if (_selectedDayId != null && entry.dayId != _selectedDayId) {
        return false;
      }
      if (_selectedProcedureKindId != null &&
          entry.procedureKindId != _selectedProcedureKindId) {
        return false;
      }
      if (_selectedParticipantId != null &&
          entry.raw.clientId != _selectedParticipantId &&
          entry.raw.companionId != _selectedParticipantId) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  List<ProcedureSessionWithConflicts> _buildProjectedEntries(
    ProcedureSessionRaw candidate, {
    required String candidateId,
  }) {
    return _scheduleProjection.project(
      savedSessions: _allEntries.map((entry) => entry.raw),
      candidate: candidate,
      candidateId: candidateId,
      workdays: _workdays,
      humans: _humans,
      procedureKinds: _procedureKinds,
      assistants: _assistants,
      programSettings: _programSettings,
    );
  }

  List<String> _formatConflictMessages(List<ScheduleConflict> conflicts) {
    return [
      for (final conflict in conflicts)
        _conflictMessageFormatter.format(
          conflict,
          humans: _humans,
          procedureKinds: _procedureKinds,
          assistants: _assistants,
        ),
    ];
  }

  void _syncSelection() {
    final visibleIds = entries.map((entry) => entry.id).toSet();
    if (_selectedEntryId != null && !visibleIds.contains(_selectedEntryId)) {
      _selectedEntryId = entries.isEmpty ? null : entries.first.id;
    } else if (_selectedEntryId == null && entries.isNotEmpty) {
      _selectedEntryId = entries.first.id;
    }
  }
}
