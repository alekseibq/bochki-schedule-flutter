import 'package:flutter/material.dart';
import 'day_permutations_content.dart';
import 'day_permutations_operations.dart';
import 'day_permutations_view_model.dart';

class DayPermutationsHost extends StatefulWidget {
  const DayPermutationsHost(
      {super.key,
      required this.dayId,
      required this.operations,
      required this.onClose,
      this.onDayNameLoaded});
  final String dayId;
  final DayPermutationsOperations operations;
  final VoidCallback onClose;
  final ValueChanged<String>? onDayNameLoaded;
  @override
  State<DayPermutationsHost> createState() => DayPermutationsHostState();
}

class DayPermutationsHostState extends State<DayPermutationsHost> {
  final _content = GlobalKey<DayPermutationsContentState>();
  DayPermutationsViewModel? _model;
  DayPermutationsSnapshot? _snapshot;
  bool _error = false;
  int _version = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant DayPermutationsHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dayId != widget.dayId) _load();
  }

  Future<void> reload() => _load();
  Future<void> _load() async {
    final version = ++_version;
    if (mounted) {
      setState(() {
        _error = false;
        _snapshot = null;
      });
    }
    try {
      final snapshot = await widget.operations.load(widget.dayId);
      if (!mounted || version != _version) return;
      _model?.dispose();
      _model = DayPermutationsViewModel(snapshot.humans,
          operations: widget.operations, dayId: widget.dayId);
      widget.onDayNameLoaded?.call(snapshot.dayName);
      setState(() => _snapshot = snapshot);
    } catch (_) {
      if (mounted && version == _version) setState(() => _error = true);
    }
  }

  Future<bool> requestClose() async =>
      await _content.currentState?.requestClose() ?? true;
  @override
  void dispose() {
    _version++;
    _model?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error) {
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Не удалось загрузить перестановки.'),
        TextButton(onPressed: _load, child: const Text('Повторить')),
        TextButton(onPressed: widget.onClose, child: const Text('Закрыть'))
      ]));
    }
    final snapshot = _snapshot;
    if (snapshot == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return DayPermutationsContent(
        key: _content,
        viewModel: _model!,
        dayName: snapshot.dayName,
        widths: snapshot.widths,
        saveWidths: widget.operations.saveWidths,
        onClose: widget.onClose);
  }
}
