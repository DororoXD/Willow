import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/watering_result.dart';

/// Shows the "+2 water" snackbar after any watering action, and a dialog for
/// stage-ups or new badges so the reward feels immediate.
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
        icon: const Icon(Icons.park, color: WillowColors.leaf, size: 40),
        title: Text(r.stageUp
            ? 'Your willow grew into a ${r.stageName}!'
            : r.justFullyWatered
                ? 'Fully watered today!'
                : 'New badge unlocked!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (r.justFullyWatered) Text('Streak: ${r.streakDays} day${r.streakDays == 1 ? '' : 's'} 🔥'),
            for (final b in r.newBadges) ...[
              const SizedBox(height: 12),
              Text('🏅 ${b.name}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(b.description, textAlign: TextAlign.center),
            ],
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Yay!'))],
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
