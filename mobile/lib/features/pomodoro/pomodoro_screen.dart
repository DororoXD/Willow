import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../models/task.dart';
import '../../services/willow_api.dart';
import '../../widgets/common.dart';
import '../../widgets/watering_feedback.dart';

enum _Phase { focus, rest }

class PomodoroScreen extends StatefulWidget {
  final Task? task;
  const PomodoroScreen({super.key, this.task});

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen> {
  _Phase _phase = _Phase.focus;
  late int _remaining = _total;
  Timer? _timer;
  int _completedToday = 0;

  int get _total => (_phase == _Phase.focus ? AppConfig.focusMinutes : AppConfig.breakMinutes) * 60;
  bool get _running => _timer?.isActive ?? false;

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 1) {
        _complete();
      } else {
        setState(() => _remaining--);
      }
    });
    setState(() {});
  }

  void _pause() {
    _timer?.cancel();
    setState(() {});
  }

  void _reset() {
    _timer?.cancel();
    setState(() => _remaining = _total);
  }

  Future<void> _complete() async {
    _timer?.cancel();
    if (_phase == _Phase.focus) {
      setState(() {
        _completedToday++;
        _phase = _Phase.rest;
        _remaining = _total;
      });
      try {
        final badges = await WillowApi.instance.finishFocusSession(
          taskId: widget.task?.id,
          minutes: AppConfig.focusMinutes,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Focus session saved. Time for a ${AppConfig.breakMinutes}-minute break.')),
        );
        for (final b in badges) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('🏅 Badge unlocked: ${b.name}')));
        }
      } catch (e) {
        if (mounted) showError(context, e);
      }
    } else {
      setState(() {
        _phase = _Phase.focus;
        _remaining = _total;
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static const _sessionsGoal = 4;

  @override
  Widget build(BuildContext context) {
    final minutes = (_remaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remaining % 60).toString().padLeft(2, '0');
    final focusing = _phase == _Phase.focus;
    const ring = Color(0xFFA9DEC0);
    final darkButton = Colors.white.withValues(alpha: .08);

    return Scaffold(
      backgroundColor: WillowColors.forest,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            children: [
              Row(
                children: [
                  RoundIconButton(
                    icon: Icons.close_rounded,
                    size: 40,
                    tooltip: 'Close',
                    background: darkButton,
                    foreground: WillowColors.onForest,
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(color: darkButton, borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      focusing
                          ? 'Focus ${(_completedToday % _sessionsGoal) + 1} of $_sessionsGoal'
                          : 'Break',
                      style: const TextStyle(color: WillowColors.onForest, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 40),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                focusing ? 'Focusing on' : 'Take a breather',
                style: const TextStyle(color: WillowColors.sage, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                widget.task?.title ?? (focusing ? 'Free focus' : 'Stretch, sip some water'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const Spacer(),

              SizedBox(
                width: 250,
                height: 250,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: 1 - _remaining / _total,
                      strokeWidth: 5,
                      strokeCap: StrokeCap.round,
                      color: focusing ? ring : WillowColors.dew,
                      backgroundColor: Colors.white.withValues(alpha: .08),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$minutes:$seconds',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 58,
                              fontWeight: FontWeight.w500,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            focusing ? '${AppConfig.breakMinutes} min break next' : 'Focus again after this',
                            style: const TextStyle(color: WillowColors.sage, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RoundIconButton(
                    icon: Icons.replay_rounded,
                    size: 52,
                    tooltip: 'Reset',
                    background: darkButton,
                    foreground: WillowColors.onForest,
                    onPressed: _reset,
                  ),
                  const SizedBox(width: 28),
                  RoundIconButton(
                    icon: _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 80,
                    tooltip: _running ? 'Pause' : 'Start',
                    background: WillowColors.onForest,
                    foreground: WillowColors.forest,
                    onPressed: _running ? _pause : _start,
                  ),
                  const SizedBox(width: 28),
                  RoundIconButton(
                    icon: Icons.skip_next_rounded,
                    size: 52,
                    tooltip: focusing ? 'Finish focus now' : 'Skip break',
                    background: darkButton,
                    foreground: WillowColors.onForest,
                    onPressed: _complete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}