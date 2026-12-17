import '../../domain/workdays/create_workday_from_source_use_case.dart';
import '../../domain/workdays/create_workday_use_case.dart';
import '../../domain/workdays/delete_workday_use_case.dart';
import '../../domain/workdays/list_workdays_use_case.dart';
import '../../domain/workdays/update_workday_use_case.dart';
import '../../domain/workdays/workday.dart';

/// A failure reported by the main window, preserving its original stack.
final class WorkdaysOperationException implements Exception {
  const WorkdaysOperationException(this.message, this.remoteStackTrace);

  final String message;
  final String? remoteStackTrace;

  @override
  String toString() => message;
}

/// Feature operations for the workdays list and editor hosts.
abstract interface class WorkdaysOperations {
  Future<List<Workday>> list();
  Future<WorkdayCopyPreview> prepareCopy(Workday day, String sourceId);
  Future<Workday> applyCopy(int token);
  Future<Workday> create(Workday workday);
  Future<Workday> update(Workday workday);
  Future<int> countReferences(String id);
  Future<void> delete(String id);
  Future<List<double>> loadColumnWidths();
  Future<void> saveColumnWidths(List<double> widths);
}

final class UseCaseWorkdaysOperations implements WorkdaysOperations {
  const UseCaseWorkdaysOperations({
    required ListWorkdaysUseCase listWorkdaysUseCase,
    required CreateWorkdayFromSourceUseCase copyWorkdayUseCase,
    required CreateWorkdayUseCase createWorkdayUseCase,
    required UpdateWorkdayUseCase updateWorkdayUseCase,
    required DeleteWorkdayUseCase deleteWorkdayUseCase,
    required Future<List<double>> Function() loadColumnWidths,
    required Future<void> Function(List<double>) saveColumnWidths,
  })  : _list = listWorkdaysUseCase,
        _copy = copyWorkdayUseCase,
        _create = createWorkdayUseCase,
        _update = updateWorkdayUseCase,
        _delete = deleteWorkdayUseCase,
        _loadColumnWidths = loadColumnWidths,
        _saveColumnWidths = saveColumnWidths;

  final ListWorkdaysUseCase _list;
  final CreateWorkdayFromSourceUseCase _copy;
  final CreateWorkdayUseCase _create;
  final UpdateWorkdayUseCase _update;
  final DeleteWorkdayUseCase _delete;
  final Future<List<double>> Function() _loadColumnWidths;
  final Future<void> Function(List<double>) _saveColumnWidths;

  @override
  Future<List<Workday>> list() => _list.execute();
  @override
  Future<WorkdayCopyPreview> prepareCopy(Workday day, String sourceId) =>
      _copy.prepare(day, sourceId);
  @override
  Future<Workday> applyCopy(int token) => _copy.apply(token);
  @override
  Future<Workday> create(Workday value) => _create.execute(value);
  @override
  Future<Workday> update(Workday value) => _update.execute(value);
  @override
  Future<int> countReferences(String id) => _delete.countReferences(id);
  @override
  Future<void> delete(String id) => _delete.execute(id);
  @override
  Future<List<double>> loadColumnWidths() => _loadColumnWidths();
  @override
  Future<void> saveColumnWidths(List<double> widths) =>
      _saveColumnWidths(widths);
}
