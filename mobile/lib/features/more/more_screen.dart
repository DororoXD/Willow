import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../services/willow_api.dart';
import '../../widgets/watering_feedback.dart';
import '../insights/risk_detail_screen.dart';
import '../journal/journal_screen.dart';
import '../pomodoro/pomodoro_screen.dart';
import '../resources/resources_screen.dart';
import '../wellness/cbi_assessment_screen.dart';
import '../wellness/mood_checkin_screen.dart';
import '../wellness/sleep_log_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _push(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Future<void> _editCapacity(BuildContext context) async {
    double value = 5;
    try {
      final profile = await WillowApi.instance.getProfile();
      value = (profile['dailyTaskCapacity'] as num?)?.toDouble() ?? 5;
    } catch (_) {}
    if (!context.mounted) return;

    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Daily task capacity'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${value.round()} tasks per day', style: Theme.of(ctx).textTheme.titleLarge),
              Slider(
                value: value,
                min: 1,
                max: 15,
                divisions: 14,
                onChanged: (v) => setLocal(() => value = v),
              ),
              const Text('Calendar days above this turn amber or red.'),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, value), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (result == null) return;
    try {
      await WillowApi.instance.updateProfile(dailyTaskCapacity: result.round());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Capacity updated')));
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(user?.displayName ?? 'You'),
            subtitle: Text(user?.email ?? ''),
          ),
          const Divider(),
          _item(context, Icons.mood, 'Mood check-in', () => _push(context, const MoodCheckinScreen())),
          _item(context, Icons.bedtime, 'Log sleep', () => _push(context, const SleepLogScreen())),
          _item(context, Icons.book_outlined, 'Journal', () => _push(context, const JournalScreen())),
          _item(context, Icons.timer_outlined, 'Focus timer', () => _push(context, const PomodoroScreen())),
          _item(context, Icons.assignment_outlined, 'Weekly check-in (CBI)',
              () => _push(context, const CbiAssessmentScreen())),
          _item(context, Icons.insights, 'Burnout risk & suggestions', () async {
            final risk = await WillowApi.instance.latestRisk();
            if (context.mounted) _push(context, RiskDetailScreen(result: risk));
          }),
          _item(context, Icons.support_agent, 'Support resources', () => _push(context, const ResourcesScreen())),
          const Divider(),
          _item(context, Icons.speed, 'Daily task capacity', () => _editCapacity(context)),
          _item(context, Icons.logout, 'Log out', () => AuthService.instance.signOut()),
        ],
      ),
    );
  }

  Widget _item(BuildContext context, IconData icon, String label, VoidCallback onTap) =>
      ListTile(leading: Icon(icon), title: Text(label), trailing: const Icon(Icons.chevron_right), onTap: onTap);
}
