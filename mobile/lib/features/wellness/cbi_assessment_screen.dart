import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../services/willow_api.dart';
import '../../widgets/common.dart';
import '../../widgets/watering_feedback.dart';
import '../insights/risk_detail_screen.dart';

class CbiAssessmentScreen extends StatefulWidget {
  final bool isBaseline;
  const CbiAssessmentScreen({super.key, this.isBaseline = false});

  @override
  State<CbiAssessmentScreen> createState() => _CbiAssessmentScreenState();
}

class _CbiAssessmentScreenState extends State<CbiAssessmentScreen> {
  static const _questions = [
    'How often do you feel tired?',
    'How often are you physically exhausted?',
    'How often are you emotionally exhausted?',
    'How often do you think, “I can’t take it anymore”?',
    'How often do you feel worn out?',
    'How often do you feel weak and susceptible to illness?',
  ];
  static const _scale = ['Never or almost never', 'Seldom', 'Sometimes', 'Often', 'Always'];

  final _answers = List<int?>.filled(_questions.length, null);
  int _index = 0;
  bool _busy = false;

  bool get _allAnswered => !_answers.contains(null);

  Future<void> _pick(int value) async {
    setState(() => _answers[_index] = value);
    if (_index < _questions.length - 1) {
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (mounted) setState(() => _index++);
    }
  }

  void _back() {
    if (_index > 0) {
      setState(() => _index--);
    } else {
      Navigator.maybePop(context);
    }
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      final result = await WillowApi.instance.submitCbi(_answers.map((a) => a!).toList());
      if (!mounted) return;
      if (widget.isBaseline) {
        Navigator.pop(context, true);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => RiskDetailScreen(result: result, justSubmitted: true)),
        );
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: WillowBackButton(onPressed: _back),
        leadingWidth: 64,
        title: Text(widget.isBaseline ? 'Baseline check-in' : 'Weekly check-in'),
        actions: [
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: FillScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (var i = 0; i < _questions.length; i++)
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 4,
                        margin: EdgeInsets.only(right: i == _questions.length - 1 ? 0 : 6),
                        decoration: BoxDecoration(
                          color: i <= _index ? WillowColors.forest : WillowColors.forest.withValues(alpha: .15),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text('${_index + 1} of ${_questions.length}', style: const TextStyle(color: WillowColors.moss, fontSize: 13)),
              const SizedBox(height: 8),
              Text(_questions[_index], style: text.headlineMedium),
              const SizedBox(height: 6),
              const Text('Think about the past few weeks.', style: TextStyle(color: WillowColors.moss)),
              const SizedBox(height: 24),

              for (var i = 0; i < _scale.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _Answer(
                    label: _scale[i],
                    selected: _answers[_index] == i,
                    onTap: () => _pick(i),
                  ),
                ),
              const Spacer(),
              if (_allAnswered)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('See my results'),
                  ),
                ),
              const Text(
                'Adapted from the Copenhagen Burnout Inventory. For self-awareness, not a diagnosis.',
                textAlign: TextAlign.center,
                style: TextStyle(color: WillowColors.moss, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Answer extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Answer({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? WillowColors.forest : Colors.white.withValues(alpha: .9),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : WillowColors.forest,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (selected) const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}