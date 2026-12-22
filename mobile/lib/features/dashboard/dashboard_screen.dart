import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/api_client.dart';
import '../../core/cache.dart';
import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../models/burnout_result.dart';
import '../../models/dashboard_data.dart';
import '../../models/garden_state.dart';
import '../../services/willow_api.dart';
import '../../widgets/common.dart';
import '../../widgets/insight_cards.dart';
import '../../widgets/water_drops.dart';
import '../../widgets/willow_tree.dart';
import '../insights/risk_detail_screen.dart';
import '../journal/journal_screen.dart';
import '../wellness/cbi_assessment_screen.dart';
import '../wellness/mood_checkin_screen.dart';
import '../wellness/sleep_log_screen.dart';

class DashboardScreen extends StatefulWidget {
  final void Function(int tab) onOpenTab;
  const DashboardScreen({super.key, required this.onOpenTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<DashboardData> _future = WillowApi.instance.dashboard();
  BurnoutResult? _cachedRisk;

  @override
  void initState() {
    super.initState();
    LocalCache.loadRisk().then((r) {
      if (r != null && mounted) setState(() => _cachedRisk = BurnoutResult.fromJson(r, fromCache: true));
    });
  }

  Future<void> _reload() async {
    setState(() {
      _future = WillowApi.instance.dashboard();
    });
    try {
      await _future;
    } catch (_) {}
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<DashboardData>(
          future: _future,
          builder: (context, snap) {
            if (snap.hasError && snap.error is ApiException && (snap.error as ApiException).isOffline) {
              return _OfflineDashboard(
                cached: _cachedRisk,
                reason: snap.error.toString(),
                onRetry: _reload,
              );
            }
            return AsyncView<DashboardData>(
              snapshot: snap,
              onRetry: _reload,
              builder: (d) => RefreshIndicator(onRefresh: _reload, child: _content(d)),
            );
          },
        ),
      ),
    );
  }

  Widget _content(DashboardData d) {
    final text = Theme.of(context).textTheme;
    final g = d.garden;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      children: [
        Text(
          DateFormat('EEEE, d MMMM').format(DateTime.now()),
          style: text.labelLarge?.copyWith(color: WillowColors.moss, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text('Hi, ${d.name ?? 'friend'}!', style: text.headlineMedium),
        const SizedBox(height: 16),

        _WillowCard(garden: g, onTap: () => widget.onOpenTab(3)),
        const SizedBox(height: 12),

        Row(
          children: [
            _CheckTile(
              icon: Icons.sentiment_satisfied_rounded,
              label: 'Mood',
              done: g.did('mood'),
              tint: WillowColors.mintSoft,
              iconColor: WillowColors.moss,
              onTap: () => _open(const MoodCheckinScreen()),
            ),
            const SizedBox(width: 8),
            _CheckTile(
              icon: Icons.bedtime_rounded,
              label: 'Sleep',
              done: g.did('sleep'),
              tint: const Color(0xFFDDEFF5),
              iconColor: WillowColors.dewDeep,
              onTap: () => _open(const SleepLogScreen()),
            ),
            const SizedBox(width: 8),
            _CheckTile(
              icon: Icons.edit_note_rounded,
              label: 'Journal',
              done: g.did('journal'),
              tint: const Color(0xFFF2EBDC),
              iconColor: const Color(0xFF9C6E2C),
              onTap: () => _open(const JournalScreen()),
            ),
            const SizedBox(width: 8),
            _CheckTile(
              icon: Icons.task_alt_rounded,
              label: 'Tasks ${g.tasksWateredToday}/3',
              done: g.tasksWateredToday >= 3,
              tint: WillowColors.frost,
              iconColor: WillowColors.forest,
              reward: '+1',
              onTap: () => widget.onOpenTab(1),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (d.personal.warning?.show ?? false) ...[
          EarlyWarningCard(
            warning: d.personal.warning!,
            onCheckIn: () => _open(const CbiAssessmentScreen()),
          ),
          const SizedBox(height: 12),
        ],

        _RiskCard(risk: d.risk, onTap: () => _open(RiskDetailScreen(result: d.risk))),
        const SizedBox(height: 12),

        if (d.personal.tips.isNotEmpty) ...[
          PersonalTipsCard(tips: d.personal.tips),
          const SizedBox(height: 12),
        ],

        Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => widget.onOpenTab(1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Today', style: text.titleMedium),
                      const Spacer(),
                      WillowTag(
                        label:
                            '${d.workloadToday.load.toStringAsFixed(0)} / ${d.workloadToday.capacity.toStringAsFixed(0)} capacity',
                        color: WillowColors.forWorkloadFlag(d.workloadToday.flag),
                        background: WillowColors.forWorkloadFlag(d.workloadToday.flag).withValues(alpha: .15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (d.todayTasks.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text('Nothing due today. Enjoy the space.'),
                    ),
                  for (final t in d.todayTasks.take(4))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            t.isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            size: 22,
                            color: t.isDone ? WillowColors.moss : WillowColors.sage,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: t.isDone ? TextDecoration.lineThrough : null,
                                color: t.isDone ? WillowColors.sage : WillowColors.forest,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (d.todayTasks.length > 4)
                    Text('+${d.todayTasks.length - 4} more', style: text.bodySmall),
                ],
              ),
            ),
          ),
        ),

        if (d.personal.summary != null) ...[
          const SizedBox(height: 12),
          WeeklySummaryCard(summary: d.personal.summary!),
        ] else if (d.insights.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Trends', style: text.titleMedium),
                  for (final i in d.insights)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            i.direction == 'down' ? Icons.trending_down_rounded : Icons.trending_up_rounded,
                            color: i.severity == 'positive' ? WillowColors.riskLow : WillowColors.amber,
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(i.message)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _WillowCard extends StatelessWidget {
  final GardenState garden;
  final VoidCallback onTap;
  const _WillowCard({required this.garden, required this.onTap});

  String get _hint {
    final left = garden.dailyThreshold - garden.dailyWaterPoints;
    if (left <= 0) return 'Fully watered!';
    if (left == 1) return 'One more to go..';
    return '$left more to go..';
  }

  @override
  Widget build(BuildContext context) {
    final g = garden;
    final drops = g.dailyWaterPoints.clamp(0, g.dailyThreshold);
    return Material(
      color: WillowColors.forest,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Your Willow', style: TextStyle(color: WillowColors.sage, fontSize: 14)),
                      Text(
                        g.stageName,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (g.streakDays > 0)
                    WillowTag(label: '${g.streakDays} days', icon: Icons.local_fire_department_rounded),
                ],
              ),
              SizedBox(
                height: 170,
                width: double.infinity,
                child: WillowTree(stage: g.treeStage, leafHealth: g.leafHealth, height: 170),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WaterDrops(filled: drops, total: g.dailyThreshold),
                      const SizedBox(height: 4),
                      Text(
                        '$drops of ${g.dailyThreshold} drops today',
                        style: const TextStyle(color: WillowColors.sage, fontSize: 13.5),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(_hint, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool done;
  final Color tint;
  final Color iconColor;
  final String reward;
  final VoidCallback onTap;

  const _CheckTile({
    required this.icon,
    required this.label,
    required this.done,
    required this.tint,
    required this.iconColor,
    required this.onTap,
    this.reward = '+2',
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: tint,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: SizedBox(
            height: 96,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(icon, color: iconColor, size: 24),
                      done
                          ? Icon(Icons.check_circle_rounded, color: iconColor, size: 18)
                          : Text(reward,
                              style: TextStyle(color: iconColor, fontWeight: FontWeight.w700, fontSize: 12)),
                    ],
                  ),
                  Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RiskCard extends StatelessWidget {
  final BurnoutResult risk;
  final VoidCallback onTap;
  const _RiskCard({required this.risk, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = WillowColors.forRisk(risk.riskLevel);
    final message = risk.riskLevel == null
        ? 'Take your weekly check-in to see your risk level.'
        : risk.tips.isNotEmpty
            ? risk.tips.first
            : 'Tap to see what is shaping your risk.';
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(16)),
                child: Icon(Icons.favorite_rounded, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(risk.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: WillowColors.moss, fontSize: 13.5)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: WillowColors.moss),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineDashboard extends StatelessWidget {
  final BurnoutResult? cached;
  final String reason;
  final VoidCallback onRetry;
  const _OfflineDashboard({required this.cached, required this.reason, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final risk = cached ?? BurnoutResult.unknown;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 24),
        const Icon(Icons.cloud_off_rounded, size: 48, color: WillowColors.moss),
        const SizedBox(height: 8),
        const Text("You're offline. Showing your last saved results.", textAlign: TextAlign.center),
        const SizedBox(height: 6),
        const Text(
          'Check your internet connection and try again.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: WillowColors.moss),
        ),
        const SizedBox(height: 16),
        _RiskCard(risk: risk, onTap: () {}),
        if (risk.date != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('From your check-in on ${prettyDate(risk.date!)}', textAlign: TextAlign.center),
          ),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    );
  }
}