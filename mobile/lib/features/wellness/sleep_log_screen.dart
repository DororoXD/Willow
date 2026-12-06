import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../services/willow_api.dart';
import '../../widgets/common.dart';
import '../../widgets/watering_feedback.dart';

class SleepLogScreen extends StatefulWidget {
  const SleepLogScreen({super.key});

  @override
  State<SleepLogScreen> createState() => _SleepLogScreenState();
}

class _SleepLogScreenState extends State<SleepLogScreen> {
  static const _min = 0.0;
  static const _max = 14.0;
  static const _step = 0.25;
  static const _qualityLabels = ['Very poor', 'Poor', 'Okay', 'Good', 'Great'];

  double _hours = 7;
  int? _quality;
  bool _busy = false;
  List<(String, double?)> _week = const [];

  @override
  void initState() {
    super.initState();
    WillowApi.instance.sleepWeek().then((w) {
      if (mounted) setState(() => _week = w);
    }).catchError((_) {});
  }

  void _nudge(double delta) => setState(() => _hours = (_hours + delta).clamp(_min, _max));

  Future<void> _save() async {
    if (_quality == null) return;
    setState(() => _busy = true);
    try {
      final result = await WillowApi.instance.logSleep(_hours, _quality!);
      if (!mounted) return;
      await showWateringFeedback(context, result);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final h = _hours.floor();
    final m = ((_hours - h) * 60).round();
    const big = TextStyle(fontSize: 56, fontWeight: FontWeight.w700, color: WillowColors.forest, height: 1);
    const unit = TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: WillowColors.forest);

    return Scaffold(
      appBar: AppBar(leading: const WillowBackButton(), leadingWidth: 64, title: const Text('Sleep')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                children: [
                  const Text('Last night you slept', style: TextStyle(color: WillowColors.moss)),
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '$h', style: big),
                      const TextSpan(text: 'h ', style: unit),
                      TextSpan(text: m.toString().padLeft(2, '0'), style: big),
                      const TextSpan(text: 'm', style: unit),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      RoundIconButton(
                        icon: Icons.remove_rounded,
                        size: 40,
                        tooltip: 'Less 15 minutes',
                        onPressed: () => _nudge(-_step),
                      ),
                      Expanded(
                        child: Slider(
                          value: _hours,
                          min: _min,
                          max: _max,
                          divisions: ((_max - _min) / _step).round(),
                          onChanged: (v) => setState(() => _hours = v),
                        ),
                      ),
                      RoundIconButton(
                        icon: Icons.add_rounded,
                        size: 40,
                        tooltip: 'More 15 minutes',
                        onPressed: () => _nudge(_step),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_week.isNotEmpty) _WeekChart(week: _week, tonight: _hours),
                  const SizedBox(height: 22),
                  Text('How well did you sleep?', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 1; i <= _qualityLabels.length; i++)
                        ChoiceChip(
                          label: Text(_qualityLabels[i - 1]),
                          selected: _quality == i,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _quality = i),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: WaterButton(
                label: 'Save and water +2',
                busy: _busy,
                onPressed: _quality == null ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  final List<(String, double?)> week;
  final double tonight;
  const _WeekChart({required this.week, required this.tonight});

  @override
  Widget build(BuildContext context) {
    final today = todayYmd();
    final values = [for (final (day, hours) in week) day == today ? tonight : hours];
    final logged = values.whereType<double>().toList();
    final avg = logged.isEmpty ? null : logged.reduce((a, b) => a + b) / logged.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .6), borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Row(
            children: [
              const Text('This week', style: TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              if (avg != null)
                Text('avg ${avg.toStringAsFixed(1)} h', style: const TextStyle(color: WillowColors.moss, fontSize: 12.5)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 110,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < week.length; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          width: 18,
                          height: 8 + 78 * ((values[i] ?? 0) / 10).clamp(0.0, 1.0),
                          decoration: BoxDecoration(
                            color: week[i].$1 == today
                                ? WillowColors.dewDeep
                                : values[i] == null
                                    ? WillowColors.dew.withValues(alpha: .2)
                                    : WillowColors.dew.withValues(alpha: .6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          DateFormat('E').format(parseYmd(week[i].$1))[0],
                          style: const TextStyle(fontSize: 11.5, color: WillowColors.moss),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}