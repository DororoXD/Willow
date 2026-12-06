import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/insights.dart';

class EarlyWarningCard extends StatelessWidget {
  final EarlyWarning warning;
  final VoidCallback onCheckIn;
  const EarlyWarningCard({super.key, required this.warning, required this.onCheckIn});

  @override
  Widget build(BuildContext context) {
    final urgent = warning.level == 'warning';
    final color = urgent ? WillowColors.rose : WillowColors.amber;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: .12), Colors.white.withValues(alpha: .8)),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(urgent ? Icons.warning_amber_rounded : Icons.visibility_outlined, color: color, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(warning.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(warning.message, style: const TextStyle(color: WillowColors.moss, fontSize: 13.5, height: 1.35)),
          for (final s in warning.signals)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(s, style: const TextStyle(fontSize: 13))),
                ],
              ),
            ),
          if (urgent)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onCheckIn, child: const Text('Take weekly check-in')),
            ),
        ],
      ),
    );
  }
}

class PersonalTipsCard extends StatefulWidget {
  final List<PersonalTip> tips;
  const PersonalTipsCard({super.key, required this.tips});

  static IconData iconFor(String name) => switch (name) {
        'calendar' => Icons.event_note_rounded,
        'task' => Icons.task_alt_rounded,
        'sleep' => Icons.bedtime_rounded,
        'focus' => Icons.timer_outlined,
        'mood' => Icons.favorite_border_rounded,
        _ => Icons.eco_rounded,
      };

  @override
  State<PersonalTipsCard> createState() => _PersonalTipsCardState();
}

class _PersonalTipsCardState extends State<PersonalTipsCard> {
  final _pages = PageController(viewportFraction: .92);
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tips = widget.tips;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Row(
            children: [
              Text('Suggestions for you', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              if (tips.length > 1)
                Text('${_page + 1} / ${tips.length}',
                    style: const TextStyle(color: WillowColors.moss, fontSize: 12.5)),
            ],
          ),
        ),
        SizedBox(
          height: 118,
          child: PageView.builder(
            controller: _pages,
            padEnds: false,
            itemCount: tips.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.only(right: 10),
              child: _TipCard(tip: tips[i]),
            ),
          ),
        ),
        if (tips.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < tips.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _page ? WillowColors.forest : WillowColors.forest.withValues(alpha: .2),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  final PersonalTip tip;
  const _TipCard({required this.tip});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: WillowColors.frost, borderRadius: BorderRadius.circular(20)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: WillowColors.mintSoft, borderRadius: BorderRadius.circular(11)),
            child: Icon(PersonalTipsCard.iconFor(tip.icon), size: 19, color: WillowColors.forest),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tip.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Expanded(
                  child: Text(
                    tip.message,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: WillowColors.moss, fontSize: 12.5, height: 1.3),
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

class WeeklySummaryCard extends StatelessWidget {
  final WeeklySummary summary;
  const WeeklySummaryCard({super.key, required this.summary});

  static String _num(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your week', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(summary.headline, style: const TextStyle(fontSize: 13.5, height: 1.35)),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, box) {
                final width = (box.maxWidth - 2 * 8) / 3;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final s in summary.stats) SizedBox(width: width, child: _StatTile(stat: s))],
                );
              },
            ),
            for (final n in summary.notes)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(n, style: const TextStyle(color: WillowColors.moss, fontSize: 12.5)),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final SummaryStat stat;
  const _StatTile({required this.stat});

  @override
  Widget build(BuildContext context) {
    final change = stat.change;
    final color = stat.better == null
        ? WillowColors.sage
        : stat.better!
            ? WillowColors.riskLow
            : WillowColors.rose;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .55), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(stat.label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: WillowColors.moss, fontSize: 11.5)),
          const SizedBox(height: 2),
          Text(
            stat.value == null ? '–' : '${WeeklySummaryCard._num(stat.value!)}${stat.unit}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              if (change != null && change != 0)
                Icon(change > 0 ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 13, color: color),
              Flexible(
                child: Text(
                  change == null
                      ? 'new'
                      : change == 0
                          ? 'same'
                          : WeeklySummaryCard._num(change.abs()),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}