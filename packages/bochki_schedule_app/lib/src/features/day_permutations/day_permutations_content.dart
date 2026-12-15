import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/humans/human.dart';
import 'day_permutations_view_model.dart';

class DayPermutationsContent extends StatefulWidget {
  const DayPermutationsContent(
      {super.key,
      required this.viewModel,
      required this.dayName,
      required this.widths,
      required this.saveWidths,
      required this.onClose});
  final DayPermutationsViewModel viewModel;
  final String dayName;
  final List<double> widths;
  final Future<void> Function(List<double>) saveWidths;
  final VoidCallback onClose;
  @override
  State<DayPermutationsContent> createState() => DayPermutationsContentState();
}

class DayPermutationsContentState extends State<DayPermutationsContent>
    with SingleTickerProviderStateMixin {
  bool trainer = false;
  bool _confirmedClose = false;
  bool _dialogOpen = false;
  String? editing;
  late List<double> widths;
  late final TabController _tabs;
  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    widths = widget.widths.length == 3 &&
            widget.widths.every((w) => w.isFinite && w >= 60)
        ? List.of(widget.widths)
        : [65, 230, 230];
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<bool> requestClose() async {
    if (_confirmedClose) {
      _confirmedClose = false;
      return true;
    }
    if (widget.viewModel.saving || _dialogOpen) return false;
    if (!widget.viewModel.awaitingFlush) return true;
    _dialogOpen = true;
    try {
      return await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                    title: const Text('Изменения не записаны'),
                    content: const Text(
                        'Изменения остаются в памяти приложения, но ещё не записаны в файл проекта. Закрыть окно?'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Вернуться')),
                      FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Закрыть'))
                    ],
                  )) ??
          false;
    } finally {
      _dialogOpen = false;
    }
  }

  Future<void> _close() async {
    if (await requestClose()) {
      _confirmedClose = widget.viewModel.awaitingFlush;
      widget.onClose();
    }
  }

  Future<void> _save() async {
    final vm = widget.viewModel;
    if (!vm.awaitingFlush) {
      final conflicts = await vm.preview();
      if (!mounted || conflicts == null) return;
      if (conflicts.isNotEmpty) {
        _dialogOpen = true;
        bool? confirmed;
        try {
          confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                    title: const Text('Обнаружены новые конфликты'),
                    content: SizedBox(
                        width: 560,
                        child: SingleChildScrollView(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                              for (final conflict in conflicts)
                                Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Text(conflict))
                            ]))),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Вернуться к перестановкам')),
                      FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Сохранить с конфликтами'))
                    ],
                  ));
        } finally {
          _dialogOpen = false;
        }
        if (confirmed != true || !mounted) return;
      }
    }
    if (await vm.save() && mounted) widget.onClose();
  }

  void _resize(int index, double delta) {
    final actual = delta.clamp(60.0 - widths[index],
        index == 2 ? double.infinity : widths[index + 1] - 60.0);
    setState(() {
      widths[index] += actual;
      if (index < 2) widths[index + 1] -= actual;
    });
    unawaited(widget.saveWidths(List.of(widths)).catchError((_) {}));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final people = trainer ? vm.trainers : vm.participants;
        final mapping = trainer ? vm.trainerMapping : vm.participantMapping;
        final selected =
            trainer ? vm.selectedTrainerId : vm.selectedParticipantId;
        final disabled = vm.saving || vm.awaitingFlush;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Перестановки: ${widget.dayName}',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              IgnorePointer(
                ignoring: disabled,
                child: TabBar(
                  controller: _tabs,
                  tabs: const [Tab(text: 'Участники'), Tab(text: 'Тренеры')],
                  onTap: (index) => setState(() {
                    trainer = index == 1;
                    editing = null;
                  }),
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    child: Text(trainer
                        ? 'Укажите перестановки между тренерами'
                        : 'Укажите перестановки между участниками')),
                OutlinedButton(
                    onPressed: disabled
                        ? null
                        : () {
                            setState(() => editing = null);
                            vm.shift(trainer: trainer);
                          },
                    child: const Text('Сместить всех'))
              ]),
              const SizedBox(height: 8),
              Expanded(
                  child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                              width: widths
                                  .reduce((a, b) => a + b)
                                  .clamp(constraints.maxWidth, double.infinity),
                              child: Column(children: [
                                Row(children: [
                                  for (var index = 0; index < 3; index++)
                                    _header(
                                        ['', 'Текущий', 'Новый'][index], index)
                                ]),
                                Expanded(
                                    child: Scrollbar(
                                        child: ListView.builder(
                                            itemCount: people.length,
                                            itemBuilder: (context, index) {
                                              final person = people[index];
                                              final value = mapping[person.id]!;
                                              final target = people.firstWhere(
                                                  (p) => p.id == value);
                                              return GestureDetector(
                                                  key: ValueKey(
                                                      'permutation_${person.id}'),
                                                  onTap: disabled ||
                                                          editing == person.id
                                                      ? null
                                                      : () {
                                                          if (editing ==
                                                              person.id) return;
                                                          setState(() =>
                                                              editing = null);
                                                          vm.select(
                                                              trainer: trainer,
                                                              id: person.id);
                                                        },
                                                  onDoubleTap: disabled ||
                                                          editing == person.id
                                                      ? null
                                                      : () {
                                                          vm.select(
                                                              trainer: trainer,
                                                              id: person.id);
                                                          setState(() =>
                                                              editing =
                                                                  person.id);
                                                        },
                                                  child: Container(
                                                      color:
                                                          selected == person.id
                                                              ? const Color(
                                                                  0xFFE7F1FB)
                                                              : Colors.white,
                                                      height: 42,
                                                      child: Row(children: [
                                                        _cell(
                                                            Text(
                                                                '${trainer ? 'С' : 'У'}${index + 1}'),
                                                            0),
                                                        _cell(
                                                            Text(person.name,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis),
                                                            1),
                                                        _cell(
                                                            editing == person.id
                                                                ? _dropdown(
                                                                    people,
                                                                    value,
                                                                    person.id)
                                                                : Text(
                                                                    target.name,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis),
                                                            2),
                                                      ])));
                                            }))),
                              ]))))),
              if (vm.error != null)
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(vm.error!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error))),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                FilledButton(
                    onPressed: vm.saving ? null : _save,
                    child: Text(
                        vm.awaitingFlush ? 'Повторить запись' : 'Сохранить')),
                const SizedBox(width: 8),
                TextButton(
                    onPressed: vm.saving ? null : _close,
                    child: const Text('Отмена')),
              ]),
            ]);
      });
  Widget _cell(Widget child, int index) => SizedBox(
      width: widths[index],
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8), child: child));
  Widget _header(String title, int index) => SizedBox(
      width: widths[index],
      height: 36,
      child: Row(children: [
        Expanded(
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.bold)))),
        MouseRegion(
            cursor: SystemMouseCursors.resizeColumn,
            child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) =>
                    _resize(index, details.delta.dx),
                child: const SizedBox(width: 8, height: 36))),
      ]));
  Widget _dropdown(List<Human> people, String value, String id) =>
      DropdownButton<String>(
        key: ValueKey('permutation_select_$id'),
        isExpanded: true,
        value: value,
        autofocus: true,
        items: [
          for (final person in people)
            DropdownMenuItem(
                value: person.id,
                child: Text(person.name, overflow: TextOverflow.ellipsis))
        ],
        onChanged: (next) {
          if (next != null) {
            widget.viewModel.swap(trainer: trainer, currentId: id, newId: next);
          }
          setState(() => editing = null);
          FocusScope.of(context).unfocus();
        },
      );
}
