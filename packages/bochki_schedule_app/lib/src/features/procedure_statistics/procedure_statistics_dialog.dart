import 'package:flutter/material.dart';
import 'procedure_statistics_content.dart';
import 'procedure_statistics_view_model.dart';

class ProcedureStatisticsDialog extends StatelessWidget {
  const ProcedureStatisticsDialog(
      {required this.viewModel, this.onAdd, this.onConfigureTotal, super.key});
  final ProcedureStatisticsViewModel viewModel;
  final Future<void> Function()? onAdd;
  final Future<void> Function()? onConfigureTotal;
  @override
  Widget build(BuildContext context) => Dialog(
      child: SizedBox(
          width: 1050,
          height: 620,
          child: ProcedureStatisticsView(
              viewModel: viewModel,
              onAdd: onAdd,
              onConfigureTotal: onConfigureTotal)));
}

class ProcedureStatisticsView extends StatelessWidget {
  const ProcedureStatisticsView(
      {required this.viewModel, this.onAdd, this.onConfigureTotal, super.key});
  final ProcedureStatisticsViewModel viewModel;
  final Future<void> Function()? onAdd;
  final Future<void> Function()? onConfigureTotal;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) {
        final table = viewModel.table;
        return ProcedureStatisticsContent(
          workdays: viewModel.workdays,
          people: table?.people ?? const [],
          kinds: table == null
              ? const []
              : table.kinds
                  .where((kind) =>
                      !viewModel.hideEmpty ||
                      table.nonEmptyKindIds.contains(kind.id))
                  .toList(),
          hideEmpty: viewModel.hideEmpty,
          onHideEmptyChanged: viewModel.setHideEmpty,
          totalFor: (person) => table?.total(person) ?? 0,
          onConfigureTotal: onConfigureTotal == null
              ? null
              : () async {
                  await onConfigureTotal!();
                  await viewModel.load();
                },
          countFor: (person, kind) => table?.count(person, kind) ?? 0,
          isLoading: viewModel.isLoading,
          error: viewModel.error,
          dayId: viewModel.dayId,
          peopleFilter: viewModel.peopleFilter,
          mode: viewModel.mode,
          onDayChanged: viewModel.setDay,
          onPeopleChanged: viewModel.setPeople,
          onModeChanged: viewModel.setMode,
          onAdd: onAdd == null
              ? null
              : () async {
                  await onAdd!();
                  await viewModel.load();
                },
        );
      });
}
