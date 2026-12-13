import '../../data/ui_settings/ui_settings_repository.dart';
import '../../domain/procedure_statistics/build_procedure_statistics_table_use_case.dart';
import '../../domain/procedure_statistics/procedure_statistics_table.dart';
import '../../domain/workdays/list_workdays_use_case.dart';
import '../../domain/workdays/workday.dart';

final class ProcedureStatisticsSnapshot {
  const ProcedureStatisticsSnapshot(
      {required this.workdays, required this.table, this.hideEmpty = true});
  final List<Workday> workdays;
  final ProcedureStatisticsTable table;
  final bool hideEmpty;
}

abstract class ProcedureStatisticsOperations {
  Future<void> setHideEmpty(bool value) async {}
  Future<ProcedureStatisticsSnapshot> load({
    required String? dayId,
    required ProcedureStatisticsPeopleFilter peopleFilter,
    required ProcedureStatisticsMode mode,
  });
}

final class UseCaseProcedureStatisticsOperations
    extends ProcedureStatisticsOperations {
  UseCaseProcedureStatisticsOperations(
      {required this.buildUseCase,
      required this.listWorkdaysUseCase,
      this.uiSettings});
  final BuildProcedureStatisticsTableUseCase buildUseCase;
  final ListWorkdaysUseCase listWorkdaysUseCase;
  final UiSettingsRepository? uiSettings;

  @override
  Future<void> setHideEmpty(bool value) async {
    final repository = uiSettings;
    if (repository != null)
      await repository
          .update(repository.settings.copyWith(statisticsHideEmpty: value));
  }

  @override
  Future<ProcedureStatisticsSnapshot> load(
          {required String? dayId,
          required ProcedureStatisticsPeopleFilter peopleFilter,
          required ProcedureStatisticsMode mode}) async =>
      ProcedureStatisticsSnapshot(
        workdays: await listWorkdaysUseCase.execute(),
        hideEmpty: uiSettings?.settings.statisticsHideEmpty ?? true,
        table: await buildUseCase.execute(
            dayId: dayId, peopleFilter: peopleFilter, mode: mode),
      );
}
