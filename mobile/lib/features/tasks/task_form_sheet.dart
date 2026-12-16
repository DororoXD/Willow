import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../models/task.dart';
import '../../services/willow_api.dart';
import '../../widgets/watering_feedback.dart';

/// Bottom sheet to add or edit a task. Returns true when saved.
Future<bool?> showTaskForm(BuildContext context, {Task? existing, DateTime? initialDate}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(top: false, child: _TaskForm(existing: existing, initialDate: initialDate)),
    ),
  );
}

class _TaskForm extends StatefulWidget {
  final Task? existing;
  final DateTime? initialDate;
  const _TaskForm({this.existing, this.initialDate});

  @override
  State<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<_TaskForm> {
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late DateTime _due = widget.existing != null
      ? parseYmd(widget.existing!.dueDate)
      : (widget.initialDate ?? DateTime.now());
  late String _priority = widget.existing?.priority ?? 'medium';
  late double _size = widget.existing?.size ?? 1;
  bool _busy = false;
  
  static const _sizes = [
    (0.5, 'Quick', 'Under 30 minutes, like replying to an email.'),
    (1.0, 'Normal', 'About 1 hour, like a short worksheet.'),
    (2.0, 'Big', 'About 2 to 3 hours, like a lab report draft.'),
    (3.0, 'Heavy', 'Most of a day, like revising for a quiz.'),
    (5.0, 'Huge', 'A full day or more, like a project demo.'),
  ];

  double get _closestSize =>
      _sizes.map((o) => o.$1).reduce((a, b) => (a - _size).abs() <= (b - _size).abs() ? a : b);

  static String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final task = Task(
      id: widget.existing?.id ?? '',
      title: _title.text.trim(),
      dueDate: ymd(_due),
      priority: _priority,
      size: _size,
    );
    try {
      if (widget.existing == null) {
        await WillowApi.instance.createTask(task);
      } else {
        await WillowApi.instance.updateTask(task.id, task.toJson());
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showError(context, e);
      setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.existing == null ? 'New task' : 'Edit task', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            autofocus: widget.existing == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'What do you need to do?'),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text('Due ${prettyDate(ymd(_due))}'),
            trailing: const Icon(Icons.edit_calendar),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _due,
                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
              );
              if (picked != null) setState(() => _due = picked);
            },
          ),
          const SizedBox(height: 8),
          const Text('Priority'),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'low', label: Text('Low')),
              ButtonSegment(value: 'medium', label: Text('Medium')),
              ButtonSegment(value: 'high', label: Text('High')),
            ],
            selected: {_priority},
            onSelectionChanged: (s) => setState(() => _priority = s.first),
          ),
          const SizedBox(height: 16),
                    const Text('Size / effort'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (value, label, _) in _sizes)
                ChoiceChip(
                  label: Text('$label · ${_fmt(value)}'),
                  selected: _closestSize == value,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _size = value),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_sizes.firstWhere((o) => o.$1 == _closestSize).$3} '
            'Counts as ${_fmt(_size)} toward your daily capacity.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          
          const SizedBox(height: 16),
          const SizedBox(height: 8),
          FilledButton(onPressed: _busy ? null : _save, child: const Text('Save')),
        ],
      ),
    );
  }
}
