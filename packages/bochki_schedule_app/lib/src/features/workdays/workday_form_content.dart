import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/workdays/create_workday_from_source_use_case.dart';
import '../../domain/workdays/workday.dart';
import 'workday_date_format.dart';
import 'workdays_view_model.dart';

/// Reusable workday editor body; dialog and child-window hosts provide chrome.
class WorkdayFormContent extends StatefulWidget {
  const WorkdayFormContent({
    required this.viewModel,
    required this.initialWorkday,
    required this.isEditing,
    required this.onSaved,
    required this.onCancel,
    super.key,
  });

  final WorkdaysViewModel viewModel;
  final Workday initialWorkday;
  final bool isEditing;
  final ValueChanged<Workday> onSaved;
  final VoidCallback onCancel;

  @override
  State<WorkdayFormContent> createState() => _WorkdayFormContentState();
}

class _WorkdayFormContentState extends State<WorkdayFormContent> {
  late final TextEditingController _name;
  late DateTime _date;
  bool _copy = false;
  String? _sourceId;

  String _label(Workday day) =>
      '${day.name} — ${formatWorkdayDate(day.calendarDate)}';

  Future<bool> _confirm(WorkdayCopyPreview preview) async {
    if (!mounted) return false;
    final empty = preview.count == 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(empty
            ? 'В исходном дне нет назначенных процедур'
            : 'В расписании исходного дня обнаружены конфликты'),
        content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(_label(preview.source)),
                  const SizedBox(height: 12),
                  Text(empty
                      ? 'Новый день будет создан с пустым расписанием.'
                      : 'При создании нового дня эти конфликты сохранятся.'),
                  for (final problem in preview.problems)
                    Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(problem)),
                ]))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(empty ? 'Создать пустой день' : 'Создать всё равно')),
        ],
      ),
    );
    return mounted && confirmed == true;
  }

  void _selectMode(bool? value) {
    setState(() => _copy = value ?? false);
    widget.viewModel.clearFormError();
  }

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialWorkday.name);
    _date = widget.initialWorkday.calendarDate;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
    );
    if (selected != null && mounted) {
      setState(() => _date = selected);
      widget.viewModel.clearFormError();
    }
  }

  Future<void> _submit() async {
    final result = widget.isEditing
        ? await widget.viewModel.updateWorkday(
            workdayId: widget.initialWorkday.id,
            rawName: _name.text,
            rawCalendarDate: formatWorkdayDate(_date),
          )
        : await widget.viewModel.createWorkday(
            sourceId: _copy ? _sourceId : null,
            confirm: _confirm,
            rawName: _name.text,
            rawCalendarDate: formatWorkdayDate(_date),
          );
    if (result != null && mounted) widget.onSaved(result);
  }

  Future<void> _showErrorDetails(String details) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Подробности ошибки'),
          content: SizedBox(
            width: 600,
            child: SingleChildScrollView(child: SelectableText(details)),
          ),
          actions: [
            TextButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: details)),
              child: const Text('Копировать'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Закрыть'),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.viewModel,
        builder: (_, __) => SingleChildScrollView(
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('workday_name_field'),
              controller: _name,
              enabled: !widget.viewModel.isSaving,
              maxLength: 20,
              decoration: const InputDecoration(labelText: 'Название'),
              onChanged: (_) => widget.viewModel.clearFormError(),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('workday_date_field'),
              onPressed: widget.viewModel.isSaving ? null : _pickDate,
              icon: const Icon(Icons.calendar_month),
              label: Text(formatWorkdayDate(_date)),
            ),
            if (!widget.isEditing) ...[
              const SizedBox(height: 12),
              const Text('Создать день'),
              RadioListTile<bool>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: false,
                  groupValue: _copy,
                  onChanged: widget.viewModel.isSaving ? null : _selectMode,
                  title: const Text('С новым расписанием')),
              RadioListTile<bool>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: true,
                  groupValue: _copy,
                  onChanged: widget.viewModel.isSaving ||
                          widget.viewModel.workdays.isEmpty
                      ? null
                      : _selectMode,
                  title: const Text('На основе дня')),
              DropdownButton<String>(
                isExpanded: true,
                value: _sourceId,
                hint: const Text('Выберите день'),
                items: [
                  for (final day in widget.viewModel.workdays)
                    DropdownMenuItem(
                        value: day.id,
                        child:
                            Text(_label(day), overflow: TextOverflow.ellipsis))
                ],
                onChanged: !_copy || widget.viewModel.isSaving
                    ? null
                    : (value) {
                        setState(() => _sourceId = value);
                        widget.viewModel.clearFormError();
                      },
              ),
            ],
            if (widget.viewModel.formErrorMessage case final message?) ...[
              const SizedBox(height: 12),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Flexible(
                  child: Text(message,
                      style: const TextStyle(color: Color(0xFFB42318))),
                ),
                if (widget.viewModel.formErrorDetails case final details?)
                  Tooltip(
                    message: widget.viewModel.formErrorSummary ?? message,
                    child: IconButton(
                      key: const Key('workday_error_details'),
                      tooltip: null,
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 24),
                      icon: const Icon(Icons.info_outline, size: 18),
                      onPressed: () => _showErrorDetails(details),
                    ),
                  ),
              ]),
            ],
            const SizedBox(height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(
                  onPressed: widget.viewModel.isSaving ? null : widget.onCancel,
                  child: const Text('Отмена')),
              const SizedBox(width: 12),
              FilledButton(
                  onPressed:
                      widget.viewModel.isSaving || (_copy && _sourceId == null)
                          ? null
                          : _submit,
                  child: Text(widget.isEditing ? 'Сохранить' : 'Создать')),
            ]),
          ],
        )),
      );
}
