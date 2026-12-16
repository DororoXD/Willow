import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../models/burnout_result.dart';
import '../../widgets/common.dart';
import '../resources/resources_screen.dart';
import '../wellness/cbi_assessment_screen.dart';

class RiskDetailScreen extends StatelessWidget {
  final BurnoutResult result;
  final bool justSubmitted;
  const RiskDetailScreen({super.key, required this.result, this.justSubmitted = false});

  static (IconData, Color) _factorStyle(String factor) => switch (factor) {
        'sleep_hours' || 'sleep_quality' => (Icons.bedtime_rounded, WillowColors.dewDeep),
        'workload' => (Icons.work_outline_rounded, WillowColors.amber),
        _ => (Icons.battery_2_bar_rounded, WillowColors.amber),
      };

  static IconData _tipIcon(String tip) {
    final t = tip.toLowerCase();
    if (t.contains('bed') || t.contains('sleep') || t.contains('phone')) return Icons.bedtime_outlined;
    if (t.contains('pomodoro')) return Icons.timer_outlined;
    if (t.contains('break') || t.contains('rest')) return Icons.self_improvement_rounded;
    if (t.contains('task') || t.contains('plan') || t.contains('calendar')) return Icons.event_note_outlined;
    if (t.contains('talk') || t.contains('support') || t.contains('counselling')) return Icons.support_agent_rounded;
    return Icons.spa_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = WillowColors.forRisk(result.riskLevel);
    final updated = result.date == null
        ? null
        : result.date == todayYmd()
            ? (justSubmitted ? 'Updated today after your check-in' : 'Updated today')
            : 'Updated ${prettyDate(result.date!)}';

    return Scaffold(
      appBar: AppBar(
        leading: const WillowBackButton(),
        leadingWidth: 64,
        title: Text(justSubmitted ? 'Your results' : 'Burnout risk'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.of(context).padding.bottom),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .75),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                SizedBox(
                  width: 190,
                  height: 110,
                  child: CustomPaint(
                    painter: _GaugePainter(value: (result.cbiScore ?? 0) / 100, color: color),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            result.cbiScore == null ? '–' : result.cbiScore!.toStringAsFixed(0),
                            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, height: 1),
                          ),
                          const SizedBox(height: 4),
                          const Text('CBI score / 100', style: TextStyle(fontSize: 11.5, color: WillowColors.moss)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(result.label, style: text.titleLarge),
                if (updated != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(updated, style: const TextStyle(color: WillowColors.moss, fontSize: 13)),
                  ),
                if (result.fromCache)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text('(saved result, you are offline)', style: TextStyle(color: WillowColors.moss)),
                  ),
              ],
            ),
          ),

          if (result.factors.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text("What's driving it", style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            for (final f in result.factors)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _factorStyle(f.factor).$2.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(_factorStyle(f.factor).$1, size: 20, color: _factorStyle(f.factor).$2),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(f.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(f.message, style: const TextStyle(color: WillowColors.moss, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],

          if (result.tips.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text('Try this week', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            SizedBox(
              height: 128,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: result.tips.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) => Container(
                  width: 160,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .75),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(_tipIcon(result.tips[i]), color: WillowColors.forest, size: 22),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Text(
                          result.tips[i],
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 22),
          if (result.showSupportResources || result.riskLevel == 'high') ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: WillowColors.rose),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ResourcesScreen())),
              icon: const Icon(Icons.support_agent_rounded),
              label: const Text('Talk to someone: support resources'),
            ),
            const SizedBox(height: 10),
          ],
          OutlinedButton(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const CbiAssessmentScreen()),
            ),
            child: Text(result.riskLevel == null ? 'Take the weekly check-in' : 'Retake weekly check-in'),
          ),
          const SizedBox(height: 16),
          Text(
            result.disclaimer,
            textAlign: TextAlign.center,
            style: const TextStyle(color: WillowColors.moss, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double value;
  final Color color;
  const _GaugePainter({required this.value, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final radius = math.min(size.width / 2, size.height) - stroke / 2;
    final center = Offset(size.width / 2, size.height - 4);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..color = WillowColors.forest.withValues(alpha: .08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, track);
    if (value > 0) canvas.drawArc(rect, math.pi, math.pi * value.clamp(0.0, 1.0), false, arc);
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.value != value || old.color != color;
}