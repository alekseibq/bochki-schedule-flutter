import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/procedure_kinds/procedure_kind.dart';

abstract interface class AccompanimentReportOperations {
  Future<({List<ProcedureKind> kinds, List<double> widths})> load();
  Future<void> setFlag(String id, bool client, bool value);
  Future<void> setWidths(List<double> widths);
  Future<void> openDocument();
}

class AccompanimentReportViewModel extends ChangeNotifier {
  AccompanimentReportViewModel(this.operations);
  final AccompanimentReportOperations operations;
  List<ProcedureKind> kinds = [];
  List<double> widths = [260, 160, 190];
  String? error;
  bool busy = false;
  bool _disposed = false;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    try {
      final snapshot = await operations.load();
      kinds = snapshot.kinds;
      if (snapshot.widths.length == 3 &&
          snapshot.widths.every((w) => w.isFinite && w >= 100))
        widths = List<double>.of(snapshot.widths)
          ..[0] = snapshot.widths[0].clamp(120, double.infinity);
      kinds.sort((a, b) {
        int rank(ProcedureKind k) => k.isCurated
            ? 0
            : k.isGrouped
                ? 1
                : 2;
        final c = rank(a).compareTo(rank(b));
        return c != 0
            ? c
            : ProcedureKind.sortKeyForName(a.name)
                .compareTo(ProcedureKind.sortKeyForName(b.name));
      });
      error = null;
    } catch (_) {
      error = 'Не удалось загрузить настройки отчёта.';
    }
    _notify();
  }

  Future<void> setFlag(ProcedureKind kind, bool client, bool value) async {
    busy = true;
    _notify();
    try {
      await operations.setFlag(kind.id, client, value);
      kinds = [
        for (final k in kinds)
          if (k.id == kind.id)
            k.copyWith(
                includeClientInAccompanimentStatistics: client ? value : null,
                includeCompanionInAccompanimentStatistics:
                    client ? null : value)
          else
            k
      ];
      error = null;
    } catch (_) {
      error = 'Не удалось сохранить настройку отчёта.';
    }
    busy = false;
    _notify();
  }

  Future<void> resize(int index, double delta, double viewportWidth) async {
    const minimumNameWidth = 120.0;
    const minimumFlagWidth = 100.0;
    final next = List<double>.of(widths);
    if (index == 0) {
      final total = widths.fold<double>(0, (a, b) => a + b);
      final extra = (viewportWidth - total).clamp(0.0, double.infinity);
      final currentName = widths[0] + extra;
      final applied = delta.clamp(
          minimumNameWidth - currentName, widths[1] - minimumFlagWidth);
      if (applied == 0) return;
      next[1] -= applied;
      next[0] = extra > 0
          ? (currentName + applied).clamp(minimumNameWidth, widths[0])
          : widths[0] + applied;
    } else if (index == 1) {
      final applied = delta.clamp(
          minimumFlagWidth - widths[1], widths[2] - minimumFlagWidth);
      if (applied == 0) return;
      next[1] += applied;
      next[2] -= applied;
    } else {
      return;
    }
    widths = next;
    _notify();
    try {
      await operations.setWidths(next);
    } catch (_) {
      error = 'Не удалось сохранить ширину столбцов.';
      _notify();
    }
  }

  Future<bool> open() async {
    busy = true;
    _notify();
    try {
      await operations.openDocument();
      error = null;
      return true;
    } catch (_) {
      error = 'Не удалось открыть отчёт. Возможно, ранее созданный файл '
          'открыт в другой программе. Закройте его и попробуйте снова.';
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }
}

class AccompanimentReportContent extends StatelessWidget {
  const AccompanimentReportContent(
      {required this.viewModel, required this.onClose, super.key});
  final AccompanimentReportViewModel viewModel;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) =>
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                    onPressed: viewModel.busy
                        ? null
                        : () async {
                            if (await viewModel.open()) onClose();
                          },
                    child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Открыть docx')))),
            const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('Учитывать в статистике сопровождений')),
            if (viewModel.error != null)
              Text(viewModel.error!, style: const TextStyle(color: Colors.red)),
            Expanded(child: LayoutBuilder(builder: (context, constraints) {
              final widths = List<double>.of(viewModel.widths);
              final total = widths.fold<double>(0, (a, b) => a + b);
              if (constraints.maxWidth > total)
                widths[0] += constraints.maxWidth - total;
              return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                      width: widths.fold<double>(0, (a, b) => a + b),
                      child: Column(children: [
                        Container(
                            height: 40,
                            color: const Color(0xFFF2F5F8),
                            child: Row(children: [
                              for (var i = 0; i < 3; i++)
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
                                                  [
                                                    'Название',
                                                    'Для участников',
                                                    'Для сопровождающих'
                                                  ][i],
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold)))),
                                      if (i < 2)
                                        Align(
                                            alignment: Alignment.centerRight,
                                            child: MouseRegion(
                                                cursor: SystemMouseCursors
                                                    .resizeColumn,
                                                child: GestureDetector(
                                                    key: Key(
                                                        'accompaniment_column_resizer_$i'),
                                                    behavior:
                                                        HitTestBehavior.opaque,
                                                    onHorizontalDragUpdate:
                                                        (event) => unawaited(
                                                            viewModel.resize(
                                                                i,
                                                                event.delta.dx,
                                                                constraints
                                                                    .maxWidth)),
                                                    child: const SizedBox(
                                                        width: 8,
                                                        height: double.infinity,
                                                        child: VerticalDivider(
                                                            width: 1)))))
                                    ]))
                            ])),
                        Expanded(
                            child: ListView.builder(
                                itemCount: viewModel.kinds.length,
                                itemBuilder: (context, index) {
                                  final k = viewModel.kinds[index];
                                  return SizedBox(
                                      height: 42,
                                      child: Row(children: [
                                        SizedBox(
                                            width: widths[0],
                                            child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8),
                                                child: Text(k.name,
                                                    overflow: TextOverflow
                                                        .ellipsis))),
                                        for (var i = 1; i < 3; i++)
                                          SizedBox(
                                              width: widths[i],
                                              child: Center(
                                                  child: Checkbox(
                                                      value: i == 1
                                                          ? k
                                                              .includeClientInAccompanimentStatistics
                                                          : k
                                                              .includeCompanionInAccompanimentStatistics,
                                                      onChanged: viewModel.busy
                                                          ? null
                                                          : (v) => unawaited(
                                                              viewModel.setFlag(
                                                                  k,
                                                                  i == 1,
                                                                  v ??
                                                                      false)))))
                                      ]));
                                })),
                      ])));
            }))
          ]));
}

class CallbackAccompanimentReportOperations
    implements AccompanimentReportOperations {
  const CallbackAccompanimentReportOperations(
      {required this.onLoad,
      required this.onSetFlag,
      required this.onSetWidths,
      required this.onOpen});
  final Future<({List<ProcedureKind> kinds, List<double> widths})> Function()
      onLoad;
  final Future<void> Function(String id, bool client, bool value) onSetFlag;
  final Future<void> Function(List<double>) onSetWidths;
  final Future<void> Function() onOpen;
  @override
  Future<({List<ProcedureKind> kinds, List<double> widths})> load() => onLoad();
  @override
  Future<void> setFlag(String id, bool client, bool value) =>
      onSetFlag(id, client, value);
  @override
  Future<void> setWidths(List<double> widths) => onSetWidths(widths);
  @override
  Future<void> openDocument() => onOpen();
}
