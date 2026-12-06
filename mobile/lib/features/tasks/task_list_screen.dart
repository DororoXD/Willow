import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../models/dashboard_data.dart';
import '../../models/task.dart';
import '../../services/willow_api.dart';
import '../../widgets/common.dart';
import '../../widgets/watering_feedback.dart';
import '../pomodoro/pomodoro_screen.dart';
import 'task_form_sheet.dart';

enum _Tab { today, upcoming, done }

class _TasksData {
  final List<Task> tasks;
  final WorkloadDay? today;
  const _TasksData(this.tasks, this.today);
}

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  late Future<_TasksData> _future = _load();
  _Tab _tab = _Tab.today;
  final _removed = <String>{};

  Future<_TasksData> _load() async {
    final today = todayYmd();
    final results = await Future.wait([
      WillowApi.instance.tasks(),
      WillowApi.instance.workload(today, today),
    ]);
    final workload = results[1] as Map<String, WorkloadDay>;
    return _TasksData(results[0] as List<Task>, workload[today]);
  }

  void _reload() => setState(() {
        _future = _load();
      });

  Future<void> _toggle(Task t) async {
    try {
      final watering = await WillowApi.instance.setTaskDone(t.id, !t.isDone);
      if (mounted && !t.isDone) await showWateringFeedback(context, watering);
      _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _edit([Task? t]) async {
    final saved = await showTaskForm(context, existing: t);
    if (saved == true) _reload();
  }

  Future<void> _delete(Task t) async {
    setState(() => _removed.add(t.id));
    try {
      await WillowApi.instance.deleteTask(t.id);
      _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  static int _rank(String p) => switch (p) { 'high' => 2, 'medium' => 1, _ => 0 };

  static int _byDueThenPriority(Task a, Task b) {
    final byDate = a.dueDate.compareTo(b.dueDate);
    return byDate != 0 ? byDate : _rank(b.priority).compareTo(_rank(a.priority));
  }

  String _capacityLine(WorkloadDay? w) {
    if (w == null) return '';
    final load = w.load == w.load.roundToDouble() ? w.load.toStringAsFixed(0) : w.load.toStringAsFixed(1);
    return '$load of ${w.capacity.toStringAsFixed(0)} capacity today';
  }

  String _capacityNote(WorkloadDay? w) => switch (w?.flag) {
        'red' => 'over your limit',
        'amber' => 'near your limit',
        _ => 'comfortable',
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<_TasksData>(
          future: _future,
          builder: (context, snap) {
            final data = snap.data;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    children: [
                      Text('Tasks', style: text.headlineMedium),
                      const Spacer(),
                      RoundIconButton(
                        icon: Icons.add_rounded,
                        size: 44,
                        tooltip: 'Add task',
                        background: WillowColors.forest,
                        foreground: Colors.white,
                        onPressed: () => _edit(),
                      ),
                    ],
                  ),
                ),
                if (data?.today != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
                    child: Text.rich(
                      TextSpan(
                        text: '${_capacityLine(data!.today)} · ',
                        style: const TextStyle(color: WillowColors.moss, fontSize: 13),
                        children: [
                          TextSpan(
                            text: _capacityNote(data.today),
                            style: TextStyle(
                              color: data.today!.flag == 'green'
                                  ? WillowColors.moss
                                  : WillowColors.forWorkloadFlag(data.today!.flag),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 14),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      for (final (tab, label) in const [
                        (_Tab.today, 'Today'),
                        (_Tab.upcoming, 'Upcoming'),
                        (_Tab.done, 'Done'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(label),
                            selected: _tab == tab,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _tab = tab),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                Expanded(
                  child: AsyncView<_TasksData>(
                    snapshot: snap,
                    onRetry: _reload,
                    builder: (d) => RefreshIndicator(
                      onRefresh: () async => _reload(),
                      child: _list(d.tasks.where((t) => !_removed.contains(t.id)).toList()),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _list(List<Task> all) {
    final today = todayYmd();
    final sections = <(String?, List<Task>)>[];

    switch (_tab) {
      case _Tab.today:
        final dueToday = all.where((t) => t.dueDate == today && (!t.isDone || t.completedDate == today)).toList()
          ..sort((a, b) {
            if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
            return _byDueThenPriority(a, b);
          });
        final overdue = all.where((t) => !t.isDone && t.dueDate.compareTo(today) < 0).toList()
          ..sort(_byDueThenPriority);
        sections.add((null, dueToday));
        if (overdue.isNotEmpty) sections.add(('Overdue', overdue));
      case _Tab.upcoming:
        sections.add((null, all.where((t) => !t.isDone && t.dueDate.compareTo(today) > 0).toList()..sort(_byDueThenPriority)));
      case _Tab.done:
        sections.add((
          null,
          all.where((t) => t.isDone).toList()
            ..sort((a, b) => (b.completedDate ?? b.dueDate).compareTo(a.completedDate ?? a.dueDate)),
        ));
    }

    final isEmpty = sections.every((s) => s.$2.isEmpty);
    final emptyText = switch (_tab) {
      _Tab.today => 'Nothing due today. Tap + to plan your day.',
      _Tab.upcoming => 'No upcoming tasks.',
      _Tab.done => 'Finished tasks show up here.',
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
      children: [
        if (isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 48),
            child: Text(emptyText, textAlign: TextAlign.center, style: const TextStyle(color: WillowColors.moss)),
          ),
        for (final (title, tasks) in sections) ...[
          if (title != null && tasks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 0, 8),
              child: Text(title, style: const TextStyle(color: WillowColors.moss, fontWeight: FontWeight.w700)),
            ),
          for (final t in tasks)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _TaskTile(
                task: t,
                onToggle: () => _toggle(t),
                onEdit: () => _edit(t),
                onDelete: () => _delete(t),
                onFocus: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PomodoroScreen(task: t))),
              ),
            ),
        ],
      ],
    );
  }
}

class _TaskTile extends StatelessWidget {
  final Task task;
  final VoidCallback onToggle, onEdit, onDelete, onFocus;

  const _TaskTile({
    required this.task,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onFocus,
  });

  String _dueLine() {
    final today = todayYmd();
    if (task.isDone) {
      final when = task.completedDate == null
          ? ''
          : task.completedDate == today
              ? ' today'
              : ' ${prettyDate(task.completedDate!)}';
      return 'Done$when';
    }
    final yesterday = ymd(DateTime.now().subtract(const Duration(days: 1)));
    final tomorrow = ymd(DateTime.now().add(const Duration(days: 1)));
    final due = task.dueDate == today
        ? 'Due today'
        : task.dueDate == yesterday
            ? 'Yesterday'
            : task.dueDate == tomorrow
                ? 'Due tomorrow'
                : (task.dueDate.compareTo(today) < 0 ? prettyDate(task.dueDate) : 'Due ${prettyDate(task.dueDate)}');
    final size = task.size == 1 ? '' : ' · size ${task.size == task.size.roundToDouble() ? task.size.toStringAsFixed(0) : task.size}';
    return '$due$size';
  }

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: WillowColors.riskHigh, borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Material(
        color: Colors.white.withValues(alpha: task.isDone ? .55 : .8),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onEdit,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 12, 12),
            child: Row(
              children: [
                _RoundCheck(done: task.isDone, onTap: onToggle),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: task.isDone ? WillowColors.sage : WillowColors.forest,
                          decoration: task.isDone ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          PriorityTag(priority: task.priority),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _dueLine(),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: WillowColors.moss, fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!task.isDone)
                  RoundIconButton(
                    icon: Icons.timer_outlined,
                    size: 38,
                    tooltip: 'Focus',
                    background: WillowColors.mintSoft,
                    onPressed: onFocus,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundCheck extends StatelessWidget {
  final bool done;
  final VoidCallback onTap;
  const _RoundCheck({required this.done, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: done,
      label: done ? 'Mark as not done' : 'Mark as done',
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? WillowColors.forest : Colors.transparent,
              border: Border.all(color: done ? WillowColors.forest : WillowColors.sage, width: 2),
            ),
            child: done ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
          ),
        ),
      ),
    );
  }
}