import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/watering_result.dart';

Future<void> showWateringFeedback(BuildContext context, WateringResult? r) async {
  if (r == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final text = r.pointsGained > 0
      ? '💧 +${r.pointsGained} water  •  ${r.dailyWaterPoints.clamp(0, r.dailyThreshold)}/${r.dailyThreshold} today'
      : 'Saved! Your willow already got water from this today.';
  messenger.showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));

  if (r.stageUp || r.justFullyWatered || r.newBadges.isNotEmpty) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        icon: Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(color: WillowColors.mintSoft, shape: BoxShape.circle),
          child: const Icon(Icons.park_rounded, color: WillowColors.forest, size: 40),
        ),
        title: Text(
          r.stageUp
              ? 'Your willow grew into a ${r.stageName}!'
              : r.justFullyWatered
                  ? 'Fully watered today!'
                  : 'New badge unlocked!',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w800, color: WillowColors.forest),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (r.justFullyWatered)
              Text(
                'Streak: ${r.streakDays} day${r.streakDays == 1 ? '' : 's'} 🔥',
                textAlign: TextAlign.center,
                style: const TextStyle(color: WillowColors.moss, fontSize: 16),
              ),
            for (final b in r.newBadges) ...[
              const SizedBox(height: 12),
              Text('🏅 ${b.name}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(b.description, textAlign: TextAlign.center, style: const TextStyle(color: WillowColors.moss)),
            ],
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(
              minimumSize: const Size(160, 48),
              padding: const EdgeInsets.symmetric(horizontal: 32),
            ),
            child: const Text('Yay!'),
          ),
        ],
      ),
    );
  }
}

void showError(BuildContext context, Object e) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(e.toString()), backgroundColor: WillowColors.riskHigh),
  );
}