import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../services/willow_api.dart';
import '../../widgets/water_drops.dart';
import '../../widgets/watering_feedback.dart';
import '../../widgets/willow_tree.dart';
import '../wellness/cbi_assessment_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pageCount = 4;

  final _pages = PageController();
  int _page = 0;
  double _capacity = 5;
  bool _busy = false;

  bool get _isLast => _page == _pageCount - 1;

  void _go(int page) =>
      _pages.animateToPage(page, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);

  Future<void> _finish({required bool takeCbi}) async {
    setState(() => _busy = true);
    try {
      await WillowApi.instance.updateProfile(dailyTaskCapacity: _capacity.round());
      if (takeCbi && mounted) {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const CbiAssessmentScreen(isBaseline: true)));
      }
      await WillowApi.instance.updateProfile(onboardingComplete: true);
      widget.onDone();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lightButton = FilledButton.styleFrom(
      backgroundColor: WillowColors.onForest,
      foregroundColor: WillowColors.forest,
    );

    return Scaffold(
      backgroundColor: WillowColors.forest,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
              child: Row(
                children: [
                  for (var i = 0; i < _pageCount; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 5),
                      width: i == _page ? 22 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _page ? WillowColors.dew : WillowColors.moss,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  const Spacer(),
                  if (!_isLast)
                    TextButton(
                      onPressed: () => _go(_pageCount - 1),
                      style: TextButton.styleFrom(foregroundColor: WillowColors.sage),
                      child: const Text('Skip'),
                    )
                  else
                    const SizedBox(height: 48),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  const _Page(
                    visual: _Tree(stage: 2),
                    title: 'Meet your willow.',
                    body: 'It grows when you look after yourself. Check in, log your sleep, journal '
                        'and finish tasks to water it.',
                    extra: Row(
                      children: [
                        WaterDrops(filled: 6, size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '6 drops a day keeps it thriving',
                            style: TextStyle(color: WillowColors.sage, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const _Page(
                    visual: _Tree(stage: 4),
                    title: 'How watering works.',
                    body: 'A rest day with just the three check-ins still fully waters your tree.',
                    extra: Column(
                      children: [
                        _RewardRow(icon: Icons.sentiment_satisfied_rounded, label: 'Mood check-in', reward: '+2'),
                        _RewardRow(icon: Icons.bedtime_rounded, label: 'Sleep log', reward: '+2'),
                        _RewardRow(icon: Icons.edit_note_rounded, label: 'Journal entry', reward: '+2'),
                        _RewardRow(icon: Icons.task_alt_rounded, label: 'Each finished task', reward: '+1 (up to 3)'),
                      ],
                    ),
                  ),
                  _Page(
                    visual: const _Tree(stage: 4),
                    title: 'Your daily capacity.',
                    body: 'How many tasks can you comfortably handle in a day? Days above this turn amber '
                        'or red on your calendar so you can spot overload early.',
                    extra: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_capacity.round()} tasks / day',
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                        ),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: WillowColors.dew,
                            inactiveTrackColor: WillowColors.moss,
                            thumbColor: WillowColors.onForest,
                          ),
                          child: Slider(
                            value: _capacity,
                            min: 1,
                            max: 15,
                            divisions: 14,
                            label: _capacity.round().toString(),
                            onChanged: (v) => setState(() => _capacity = v),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const _Page(
                    visual: _Tree(stage: 5),
                    title: 'A quick baseline check-in.',
                    body: 'Six short questions from the Copenhagen Burnout Inventory give Willow a starting '
                        "point. You'll repeat it once a week. This is for self-awareness, not a diagnosis.",
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_isLast)
                    FilledButton(style: lightButton, onPressed: () => _go(_page + 1), child: const Text('Continue'))
                  else ...[
                    FilledButton(
                      style: lightButton,
                      onPressed: _busy ? null : () => _finish(takeCbi: true),
                      child: const Text('Start check-in'),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: WillowColors.sage),
                      onPressed: _busy ? null : () => _finish(takeCbi: false),
                      child: const Text('Skip for now'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tree extends StatelessWidget {
  final int stage;
  const _Tree({required this.stage});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 280,
      width: double.infinity,
      child: WillowTree(stage: stage, height: 260),
    );
  }
}
class _Page extends StatelessWidget {
  final Widget visual;
  final String title;
  final String body;
  final Widget? extra;

  const _Page({required this.visual, required this.title, required this.body, this.extra});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          visual,
          const SizedBox(height: 36),
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700, height: 1.15),
          ),
          const SizedBox(height: 12),
          Text(body, style: const TextStyle(color: WillowColors.onForest, fontSize: 15, height: 1.45)),
          if (extra != null) ...[const SizedBox(height: 20), extra!],
        ],
      ),
    );
  }
}

class _RewardRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String reward;
  const _RewardRow({required this.icon, required this.label, required this.reward});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, color: WillowColors.sage, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(color: WillowColors.onForest))),
          const Icon(Icons.water_drop_rounded, color: WillowColors.dew, size: 16),
          const SizedBox(width: 4),
          Text(reward, style: const TextStyle(color: WillowColors.dew, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}