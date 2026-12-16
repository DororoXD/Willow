import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../services/willow_api.dart';
import '../../widgets/common.dart';
import '../../widgets/watering_feedback.dart';

class MoodCheckinScreen extends StatefulWidget {
  const MoodCheckinScreen({super.key});

  @override
  State<MoodCheckinScreen> createState() => _MoodCheckinScreenState();
}

class _MoodCheckinScreenState extends State<MoodCheckinScreen> {
  static const _options = [
    (1, Icons.sentiment_very_dissatisfied_rounded, 'Awful'),
    (2, Icons.sentiment_dissatisfied_rounded, 'Low'),
    (3, Icons.sentiment_neutral_rounded, 'Okay'),
    (4, Icons.sentiment_satisfied_rounded, 'Good'),
    (5, Icons.sentiment_very_satisfied_rounded, 'Great'),
  ];

  int? _score;
  bool _busy = false;

  Future<void> _save() async {
    if (_score == null) return;
    setState(() => _busy = true);
    try {
      final result = await WillowApi.instance.logMood(_score!);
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
    final selected = _score == null ? null : _options[_score! - 1];

    return Scaffold(
      appBar: AppBar(leading: const WillowBackButton(), leadingWidth: 64, title: const Text('Mood check-in')),
      body: SafeArea(
        child: FillScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('How are you\nfeeling today?', style: text.headlineMedium),
              const Spacer(),
              const SizedBox(height: 16),

              Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: .45),
                  ),
                  child: Icon(
                    selected?.$2 ?? Icons.sentiment_neutral_rounded,
                    size: 110,
                    color: selected == null ? WillowColors.sage : WillowColors.forest,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                selected?.$3 ?? 'Tap a face below',
                textAlign: TextAlign.center,
                style: text.titleLarge?.copyWith(color: selected == null ? WillowColors.moss : WillowColors.forest),
              ),
              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .85),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final (value, icon, label) in _options)
                      Semantics(
                        button: true,
                        selected: _score == value,
                        label: label,
                        child: InkResponse(
                          onTap: () => setState(() => _score = value),
                          radius: 28,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _score == value ? WillowColors.mintMid : Colors.transparent,
                            ),
                            child: Icon(
                              icon,
                              size: 30,
                              color: _score == value ? WillowColors.forest : WillowColors.sage,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Spacer(flex: 2),
              const SizedBox(height: 24),
              WaterButton(
                label: 'Save and water +2',
                busy: _busy,
                onPressed: _score == null ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}