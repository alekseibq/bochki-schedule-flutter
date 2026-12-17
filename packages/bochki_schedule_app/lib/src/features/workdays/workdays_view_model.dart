import 'package:flutter/foundation.dart';

import '../../domain/workdays/create_workday_from_source_use_case.dart';
import '../../domain/workdays/create_workday_use_case.dart';
import '../../domain/workdays/delete_workday_use_case.dart';
import '../../domain/workdays/list_workdays_use_case.dart';
import '../../domain/workdays/update_workday_use_case.dart';
import '../../domain/workdays/workday.dart';
import '../../domain/workdays/workday_defaults.dart';
import '../../domain/workdays/workdays_validation_exception.dart';
import 'workdays_operations.dart';

final class WorkdaysViewModel extends ChangeNotifier {
  WorkdaysViewModel({
    required ListWorkdaysUseCase listWorkdaysUseCase,
    required CreateWorkdayFromSourceUseCase copyWorkdayUseCase,
    required CreateWorkdayUseCase createWorkdayUseCase,
    required UpdateWorkdayUseCase updateWorkdayUseCase,
    required DeleteWorkdayUseCase deleteWorkdayUseCase,
    WorkdayDefaults? defaults,
  })  : _operations = UseCaseWorkdaysOperations(
          listWorkdaysUseCase: listWorkdaysUseCase,
          copyWorkdayUseCase: copyWorkdayUseCase,
          createWorkdayUseCase: createWorkdayUseCase,
          updateWorkdayUseCase: updateWorkdayUseCase,
          deleteWorkdayUseCase: deleteWorkdayUseCase,
          loadColumnWidths: () async => const [],
          saveColumnWidths: (_) async {},
        ),
        _defaults = defaults ?? const WorkdayDefaults();

  WorkdaysViewModel.fromOperations(
    WorkdaysOperations operations, {
    WorkdayDefaults? defaults,
  })  : _operations = operations,
        _defaults = defaults ?? const WorkdayDefaults();

  final WorkdaysOperations _operations;
  final WorkdayDefaults _defaults;

  List<Workday> _workdays = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _loadErrorMessage;
  String? _formErrorMessage;
  String? _formErrorDetails;
  String? _formErrorSummary;
  String? _actionErrorMessage;

  List<Workday> get workdays => _workdays;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get loadErrorMessage => _loadErrorMessage;
  String? get formErrorMessage => _formErrorMessage;
  String? get formErrorDetails => _formErrorDetails;
  String? get formErrorSummary => _formErrorSummary;
  String? get actionErrorMessage => _actionErrorMessage;

  Future<void> loadWorkdays() async {
    _isLoading = true;
    _loadErrorMessage = null;
    notifyListeners();

    try {
      _workdays = await _operations.list();
    } catch (_) {
      _loadErrorMessage = 'Не удалось загрузить дни.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Workday suggestDraftWorkday() => _defaults.createDraft(_workdays);

  Future<int> countReferences(String workdayId) =>
      _operations.countReferences(workdayId);

  Future<List<double>> loadColumnWidths() => _operations.loadColumnWidths();

  Future<void> saveColumnWidths(List<double> widths) =>
      _operations.saveColumnWidths(widths);

  void clearFormError() {
    if (_formErrorMessage == null) {
      return;
    }
    _formErrorMessage = null;
    _formErrorDetails = null;
    _formErrorSummary = null;
    notifyListeners();
  }

  void clearActionError() {
    _actionErrorMessage = null;
  }

  Future<Workday?> createWorkday({
    required String rawName,
    required String rawCalendarDate,
    String? sourceId,
    Future<bool> Function(WorkdayCopyPreview)? confirm,
  }) {
    return _runFormCommand(() async {
      final draft = _buildWorkday(
          id: 'new', rawName: rawName, rawCalendarDate: rawCalendarDate);
      final Workday createdWorkday;
      if (sourceId == null) {
        createdWorkday = await _operations.create(draft);
      } else {
        final preview = await _operations.prepareCopy(draft, sourceId);
        if (preview.needsConfirmation &&
            (confirm == null || !await confirm(preview))) return null;
        createdWorkday = await _operations.applyCopy(preview.token);
      }
      _workdays = _sortEntries([..._workdays, createdWorkday]);
      return createdWorkday;
    });
  }

  Future<Workday?> updateWorkday({
    required String workdayId,
    required String rawName,
    required String rawCalendarDate,
  }) {
    return _runFormCommand(() async {
      final updatedWorkday = await _operations.update(
        _buildWorkday(
          id: workdayId,
          rawName: rawName,
          rawCalendarDate: rawCalendarDate,
        ),
      );
      _workdays = _sortEntries(
        _workdays
            .map(
              (workday) =>
                  workday.id == updatedWorkday.id ? updatedWorkday : workday,
            )
            .toList(growable: false),
      );
      return updatedWorkday;
    });
  }

  Future<bool> deleteWorkday(String workdayId) async {
    _actionErrorMessage = null;
    _isSaving = true;
    notifyListeners();

    try {
      await _operations.delete(workdayId);
      _workdays = _workdays
          .where((workday) => workday.id != workdayId)
          .toList(growable: false);
      return true;
    } on WorkdaysValidationException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Не удалось удалить день.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<Workday?> _runFormCommand(
    Future<Workday?> Function() action,
  ) async {
    if (_isSaving) return null;
    _formErrorMessage = null;
    _formErrorDetails = null;
    _formErrorSummary = null;
    _actionErrorMessage = null;
    _isSaving = true;
    notifyListeners();

    try {
      return await action();
    } on WorkdaysValidationException catch (error) {
      _formErrorMessage = error.message;
      return null;
    } catch (error, stackTrace) {
      // A list host can surface action errors in a snackbar, but the native
      // editor is hosted on its own. Keep form-save failures with the form so
      // both hosts visibly preserve the failed edit.
      _formErrorMessage = 'Не удалось сохранить изменения.';
      _formErrorSummary = error.toString();
      final trace =
          error is WorkdaysOperationException && error.remoteStackTrace != null
              ? error.remoteStackTrace!
              : stackTrace.toString();
      _formErrorDetails = '${error.toString()}\n\n$trace';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Workday _buildWorkday({
    required String id,
    required String rawName,
    required String rawCalendarDate,
  }) {
    return Workday(
      id: id,
      name: rawName,
      calendarDate: _parseRequiredDate(rawCalendarDate),
    );
  }

  DateTime _parseRequiredDate(String rawValue) {
    final normalizedValue = rawValue.trim();
    if (normalizedValue.isEmpty) {
      throw const WorkdaysValidationException('Укажите дату.');
    }
    final parts = normalizedValue.split('.');
    if (parts.length != 3) {
      throw const WorkdaysValidationException(
        'Дата должна быть в формате дд.мм.гггг.',
      );
    }
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) {
      throw const WorkdaysValidationException(
        'Дата должна быть в формате дд.мм.гггг.',
      );
    }
    final parsedDate = DateTime(year, month, day);
    if (parsedDate.year != year ||
        parsedDate.month != month ||
        parsedDate.day != day) {
      throw const WorkdaysValidationException(
        'Дата должна быть в формате дд.мм.гггг.',
      );
    }
    return parsedDate;
  }

  List<Workday> _sortEntries(List<Workday> workdays) {
    final sortedWorkdays = [...workdays];
    sortedWorkdays.sort((left, right) {
      final dateComparison = left.calendarDate.compareTo(right.calendarDate);
      if (dateComparison != 0) {
        return dateComparison;
      }
      return Workday.sortKeyForName(left.name)
          .compareTo(Workday.sortKeyForName(right.name));
    });
    return List<Workday>.unmodifiable(sortedWorkdays);
  }
}
