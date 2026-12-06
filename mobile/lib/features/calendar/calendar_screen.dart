import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../models/dashboard_data.dart';
import '../../models/task.dart';
import '../../services/willow_api.dart';
import '../../widgets/common.dart';
import '../../widgets/water_drops.dart';
import '../../widgets/watering_feedback.dart';
import '../tasks/task_form_sheet.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focused = DateTime.now();
  DateTime _selected = DateTime.now();
  Map<String, WorkloadDay> _workload = {};
  List<Task> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMonth();
  }

  Future<void> _loadMonth() async {
    setState(() => _loading = true);
    final start = DateTime(_focused.year, _focused.month, 1);
    final end = DateTime(_focused.year, _focused.month + 1, 0);
    try {
      final results = await Future.wait([
        WillowApi.instance.workload(ymd(start), ymd(end)),
        WillowApi.instance.tasks(from: ymd(start), to: ymd(end)),
      ]);
      if (!mounted) return;
      setState(() {
        _workload = results[0] as Map<String, WorkloadDay>;
        _tasks = results[1] as List<Task>;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeMonth(int delta) {
    setState(() => _focused = DateTime(_focused.year, _focused.month + delta, 1));
    _loadMonth();
  }

  Future<void> _openForm({Task? existing}) async {
    final saved = await showTaskForm(context, existing: existing, initialDate: _selected);
    if (saved == true) _loadMonth();
  }

  List<Task> _tasksOn(DateTime d) => _tasks.where((t) => t.dueDate == ymd(d)).toList();

  Widget _dayCell(DateTime day, {bool selected = false, bool today = false}) {
    final info = _workload[ymd(day)];
    final hasTasks = info != null && info.taskCount > 0;
    final flag = info?.flag;

    final Widget mark;
    if (!hasTasks) {
      mark = const SizedBox(height: 3);
    } else if (flag == 'green') {
      mark = Container(width: 4, height: 4, decoration: const BoxDecoration(color: WillowColors.moss, shape: BoxShape.circle));
    } else {
      mark = Container(
        width: 14,
        height: 3,
        decoration: BoxDecoration(color: WillowColors.forWorkloadFlag(flag), borderRadius: BorderRadius.circular(2)),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? WillowColors.forest
                : today
                    ? WillowColors.mintSoft
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '${day.day}',
            style: TextStyle(
              color: selected ? Colors.white : WillowColors.forest,
              fontWeight: selected || today ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 3),
        mark,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final dayTasks = _tasksOn(_selected);
    final info = _workload[ymd(_selected)];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadMonth,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
            children: [
              Row(
                children: [
                  Text(DateFormat('MMMM').format(_focused), style: text.headlineMedium),
                  if (_focused.year != DateTime.now().year)
                    Padding(
                      padding: const EdgeInsets.only(left: 8, top: 6),
                      child: Text('${_focused.year}', style: const TextStyle(color: WillowColors.moss)),
                    ),
                  const Spacer(),
                  RoundIconButton(icon: Icons.chevron_left_rounded, size: 36, tooltip: 'Previous month', onPressed: () => _changeMonth(-1)),
                  const SizedBox(width: 8),
                  RoundIconButton(icon: Icons.chevron_right_rounded, size: 36, tooltip: 'Next month', onPressed: () => _changeMonth(1)),
                ],
              ),
              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .6),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    TableCalendar<Task>(
                      firstDay: DateTime.utc(2024, 1, 1),
                      lastDay: DateTime.utc(2030, 12, 31),
                      focusedDay: _focused,
                      headerVisible: false,
                      rowHeight: 50,
                      daysOfWeekHeight: 26,
                      selectedDayPredicate: (d) => isSameDay(d, _selected),
                      startingDayOfWeek: StartingDayOfWeek.monday,
                      availableCalendarFormats: const {CalendarFormat.month: 'Month'},
                      availableGestures: AvailableGestures.horizontalSwipe,
                      calendarStyle: const CalendarStyle(outsideDaysVisible: false),
                      onDaySelected: (selected, focused) => setState(() {
                        _selected = selected;
                        _focused = focused;
                      }),
                      onPageChanged: (focused) {
                        setState(() => _focused = focused);
                        _loadMonth();
                      },
                      calendarBuilders: CalendarBuilders<Task>(
                        dowBuilder: (_, day) => Center(
                          child: Text(
                            DateFormat('E').format(day)[0],
                            style: const TextStyle(color: WillowColors.moss, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                        defaultBuilder: (_, day, __) => _dayCell(day),
                        todayBuilder: (_, day, __) => _dayCell(day, today: true),
                        selectedBuilder: (_, day, __) => _dayCell(day, selected: true),
                        markerBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Legend(color: WillowColors.moss, label: 'Light', dot: true),
                        _Legend(color: WillowColors.amber, label: 'Near capacity'),
                        _Legend(color: WillowColors.rose, label: 'Overloaded'),
                      ],
                    ),
                  ],
                ),
              ),
              if (_loading) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
              const SizedBox(height: 18),

              Row(
                children: [
                  Text(prettyDate(ymd(_selected)), style: text.titleMedium),
                  const Spacer(),
                  if (info != null && info.taskCount > 0)
                    WillowTag(
                      label: '${_num(info.load)} / ${_num(info.capacity)} load',
                      icon: info.flag == 'green' ? null : Icons.warning_amber_rounded,
                      color: info.flag == 'green' ? WillowColors.moss : WillowColors.forWorkloadFlag(info.flag),
                      background: (info.flag == 'green' ? WillowColors.moss : WillowColors.forWorkloadFlag(info.flag))
                          .withValues(alpha: .14),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    if (dayTasks.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No tasks scheduled.', style: TextStyle(color: WillowColors.moss)),
                      ),
                    for (final t in dayTasks)
                      _DayTask(
                        task: t,
                        showMove: info != null && info.flag != 'green' && !t.isDone,
                        onTap: () => _openForm(existing: t),
                      ),
                    InkWell(
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                      onTap: _openForm,
                      child: const Padding(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, 14),
                        child: Row(
                          children: [
                            Icon(Icons.add_rounded, size: 20, color: WillowColors.moss),
                            SizedBox(width: 8),
                            Text('Add task', style: TextStyle(color: WillowColors.moss, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _num(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}

class _DayTask extends StatelessWidget {
  final Task task;
  final bool showMove;
  final VoidCallback onTap;
  const _DayTask({required this.task, required this.showMove, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final size = task.size == task.size.roundToDouble() ? task.size.toStringAsFixed(0) : '${task.size}';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 4),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: PriorityTag.colorFor(task.priority),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: task.isDone ? TextDecoration.lineThrough : null,
                        color: task.isDone ? WillowColors.sage : WillowColors.forest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Size $size · ${task.priority} priority',
                      style: const TextStyle(color: WillowColors.moss, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              if (showMove)
                Center(
                  child: TextButton(onPressed: onTap, child: const Text('Move')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  final bool dot;
  const _Legend({required this.color, required this.label, this.dot = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Row(
        children: [
          Container(
            width: dot ? 5 : 12,
            height: dot ? 5 : 3,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 11.5, color: WillowColors.moss)),
        ],
      ),
    );
  }
}