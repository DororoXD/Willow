import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/garden_state.dart';
import '../../services/willow_api.dart';
import '../../widgets/common.dart';
import '../../widgets/water_drops.dart';
import '../../widgets/willow_tree.dart';

class GardenScreen extends StatefulWidget {
  const GardenScreen({super.key});

  @override
  State<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends State<GardenScreen> {
  late Future<GardenState> _future = WillowApi.instance.garden();

  void _reload() => setState(() {
        _future = WillowApi.instance.garden();
      });

  static const _badgeIcons = {
    'first_drop': Icons.water_drop_rounded,
    'green_thumb': Icons.eco_rounded,
    'deep_roots': Icons.park_rounded,
    'focus_master': Icons.timer_rounded,
    'reflective_mind': Icons.edit_note_rounded,
    'well_rested': Icons.bedtime_rounded,
    'grand_willow': Icons.emoji_events_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(bodyColor: WillowColors.onForest, displayColor: WillowColors.onForest),
        iconTheme: const IconThemeData(color: WillowColors.onForest),
      ),
      child: Scaffold(
        backgroundColor: WillowColors.forest,
        body: SafeArea(
          bottom: false,
          child: FutureBuilder<GardenState>(
            future: _future,
            builder: (context, snap) => AsyncView<GardenState>(
              snapshot: snap,
              onRetry: _reload,
              builder: (g) => RefreshIndicator(onRefresh: () async => _reload(), child: _content(g)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(GardenState g) {
    final text = Theme.of(context).textTheme.apply(
          bodyColor: WillowColors.onForest,
          displayColor: Colors.white,
        );
    final earned = g.earnedBadges.map((b) => b.id).toSet();
    final drops = g.dailyWaterPoints.clamp(0, g.dailyThreshold);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      children: [
        Row(
          children: [
            Text('Your garden', style: text.headlineMedium),
            const Spacer(),
            if (g.streakDays > 0)
              WillowTag(label: '${g.streakDays}-day streak', icon: Icons.local_fire_department_rounded),
          ],
        ),
        SizedBox(
          height: 280,
          child: WillowTree(stage: g.treeStage, leafHealth: g.leafHealth, height: 260),
          ),
        Text(g.stageName, style: text.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Text(
          g.nextStageName == null
              ? 'Your willow is fully grown'
              : '${g.daysToNext} more watered day${g.daysToNext == 1 ? '' : 's'} until ${g.nextStageName}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: WillowColors.sage),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(40, 12, 40, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: g.stageProgress,
              minHeight: 6,
              color: WillowColors.dew,
              backgroundColor: Colors.white.withValues(alpha: .12),
            ),
          ),
        ),
        if (g.leafHealth < 1)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Your willow looks a little thin. Water it today and its leaves will come back.',
              textAlign: TextAlign.center,
              style: TextStyle(color: WillowColors.amber),
            ),
          ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            WaterDrops(filled: drops, total: g.dailyThreshold, size: 20),
            const SizedBox(width: 8),
            Text('$drops of ${g.dailyThreshold} drops today', style: const TextStyle(color: WillowColors.sage)),
          ],
        ),
        const SizedBox(height: 18),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .06),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('This week', style: text.titleMedium),
              for (final c in g.challenges)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(c.title, style: const TextStyle(fontSize: 14))),
                          Text('${c.value}/${c.target}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: c.value / c.target,
                          minHeight: 6,
                          color: c.completed ? WillowColors.amber : const Color(0xFFA9DEC0),
                          backgroundColor: Colors.white.withValues(alpha: .12),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        LayoutBuilder(
          builder: (context, box) {
            final width = (box.maxWidth - 3 * 8) / 4;
            return Wrap(
              spacing: 8,
              runSpacing: 14,
              children: [
                for (final b in g.allBadges)
                  Tooltip(
                    message: b.description,
                    triggerMode: TooltipTriggerMode.tap,
                    child: SizedBox(
                      width: width,
                      child: Column(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: earned.contains(b.id)
                                  ? const Color(0xFFA9DEC0).withValues(alpha: .18)
                                  : Colors.white.withValues(alpha: .06),
                              border: Border.all(
                                color: earned.contains(b.id)
                                    ? const Color(0xFFA9DEC0).withValues(alpha: .6)
                                    : Colors.white.withValues(alpha: .12),
                              ),
                            ),
                            child: Icon(
                              earned.contains(b.id)
                                  ? (_badgeIcons[b.id] ?? Icons.military_tech_rounded)
                                  : Icons.lock_outline_rounded,
                              size: 22,
                              color: earned.contains(b.id) ? const Color(0xFFA9DEC0) : Colors.white.withValues(alpha: .35),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            b.name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: WillowColors.onForest.withValues(alpha: earned.contains(b.id) ? 1 : .55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}