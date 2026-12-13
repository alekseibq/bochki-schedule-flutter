import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/procedure_kinds/procedure_kind.dart';

abstract interface class StatisticsTotalOperations {
  Future<({List<ProcedureKind> kinds, List<double> widths})> load();
  Future<void> setIncluded(String id, bool included);
  Future<void> setWidths(List<double> widths);
}

class StatisticsTotalViewModel extends ChangeNotifier {
  StatisticsTotalViewModel(this.operations);
  final StatisticsTotalOperations operations;
  List<ProcedureKind> kinds = [];
  List<double> widths = [320, 150];
  String? error;
  bool saving = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  List<List<ProcedureKind>> get groups {
    final groups = [
      kinds.where((kind) => kind.isCurated).toList(),
      kinds.where((kind) => kind.isGrouped).toList(),
      kinds.where((kind) => !kind.isCurated && !kind.isGrouped).toList(),
    ];
    for (final group in groups) {
      group.sort((a, b) => ProcedureKind.sortKeyForName(a.name)
          .compareTo(ProcedureKind.sortKeyForName(b.name)));
    }
    return groups;
  }

  Future<void> load() async {
    try {
      final result = await operations.load();
      kinds = result.kinds;
      if (result.widths.length == 2 &&
          result.widths.every((w) => w.isFinite && w >= 100))
        widths = result.widths;
      error = null;
    } catch (_) {
      error = 'Не удалось загрузить настройки итога.';
    }
    _notify();
  }

  Future<void> setIncluded(ProcedureKind kind, bool included) async {
    saving = true;
    _notify();
    try {
      await operations.setIncluded(kind.id, included);
      kinds = [
        for (final item in kinds)
          if (item.id == kind.id)
            item.copyWith(countInTotal: included)
          else
            item
      ];
      error = null;
    } catch (_) {
      error = 'Не удалось сохранить настройку итога.';
    } finally {
      saving = false;
      _notify();
    }
  }

  Future<void> resize(int index, double delta) async {
    final next = List<double>.of(widths);
    next[index] = (next[index] + delta).clamp(100, 1000);
    widths = next;
    _notify();
    try {
      await operations.setWidths(next);
    } catch (_) {
      error = 'Не удалось сохранить ширину столбцов.';
      _notify();
    }
  }
}

class StatisticsTotalContent extends StatelessWidget {
  const StatisticsTotalContent(
      {required this.viewModel, required this.onClose, super.key});
  final StatisticsTotalViewModel viewModel;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) {
        final groups = viewModel.groups;
        final widths = viewModel.widths;
        return Column(children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton(
                key: const Key('statistics_total_ok'),
                onPressed: viewModel.saving ? null : onClose,
                child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Text('Ок')),
              ),
            ),
          ),
          if (viewModel.error != null)
            Text(viewModel.error!, style: const TextStyle(color: Colors.red)),
          Expanded(
              child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                      width: widths[0] + widths[1],
                      child: Column(children: [
                        Container(
                            height: 36,
                            color: const Color(0xFFF2F5F8),
                            child: Row(children: [
                              for (var i = 0; i < 2; i++)
                                SizedBox(
                                    width: widths[i],
                                    child: Stack(children: [
                                      Align(
                                          alignment: Alignment.centerLeft,
                                          child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8),
                                              child: Text(
                                                  i == 0
                                                      ? 'Процедура'
                                                      : 'Учет в Итого',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold)))),
                                      Align(
                                          alignment: Alignment.centerRight,
                                          child: MouseRegion(
                                              cursor: SystemMouseCursors
                                                  .resizeColumn,
                                              child: GestureDetector(
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  onHorizontalDragUpdate:
                                                      (event) => unawaited(
                                                          viewModel.resize(i,
                                                              event.delta.dx)),
                                                  child: const SizedBox(
                                                      width: 8,
                                                      height: double.infinity,
                                                      child: VerticalDivider(
                                                          width: 1))))),
                                    ])),
                            ])),
                        Expanded(
                            child: ListView(children: [
                          for (var i = 0; i < groups.length; i++) ...[
                            if (i > 0)
                              const Divider(
                                  height: 1, color: Color(0xFFD7DFE8)),
                            for (final kind in groups[i])
                              SizedBox(
                                  height: 42,
                                  child: Row(children: [
                                    SizedBox(
                                        width: widths[0],
                                        child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8),
                                            child: Text(kind.name,
                                                overflow:
                                                    TextOverflow.ellipsis))),
                                    SizedBox(
                                        width: widths[1],
                                        child: Center(
                                            child: Checkbox(
                                                value: kind.countInTotal,
                                                onChanged: viewModel.saving
                                                    ? null
                                                    : (value) => unawaited(
                                                        viewModel.setIncluded(
                                                            kind,
                                                            value ?? false))))),
                                  ])),
                          ],
                        ])),
                      ]))))
        ]);
      });
}

class CallbackStatisticsTotalOperations implements StatisticsTotalOperations {
  const CallbackStatisticsTotalOperations(
      {required this.onLoad,
      required this.onSetIncluded,
      required this.onSetWidths});
  final Future<({List<ProcedureKind> kinds, List<double> widths})> Function()
      onLoad;
  final Future<void> Function(String id, bool included) onSetIncluded;
  final Future<void> Function(List<double> widths) onSetWidths;
  @override
  Future<({List<ProcedureKind> kinds, List<double> widths})> load() => onLoad();
  @override
  Future<void> setIncluded(String id, bool included) =>
      onSetIncluded(id, included);
  @override
  Future<void> setWidths(List<double> widths) => onSetWidths(widths);
}
