import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../services/willow_api.dart';
import '../../widgets/watering_feedback.dart';

class JournalEditorScreen extends StatefulWidget {
  final String? prompt;
  const JournalEditorScreen({super.key, this.prompt});

  static String promptForToday() => _JournalEditorScreenState._prompts[DateTime.now().day % _JournalEditorScreenState._prompts.length];

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  final _text = TextEditingController();
  bool _busy = false;

  static const _prompts = [
    'What took most of your energy today?',
    'One small thing that went well...',
    "What's on your mind right now?",
  ];

  Future<void> _save() async {
    if (_text.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final result = await WillowApi.instance.addJournal(_text.text.trim());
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
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prompt = widget.prompt ?? JournalEditorScreen.promptForToday();
    final media = MediaQuery.of(context);
    final short = media.size.height - media.viewInsets.bottom < 420;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: short ? 48 : null,
        title: const Text('New entry', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton(
              onPressed: _busy ? null : _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 22),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        minimum: EdgeInsets.symmetric(horizontal: 16, vertical: short ? 4 : 16),
        child: LayoutBuilder(
          builder: (context, constraints) => ListView(
            padding: EdgeInsets.zero,
            children: [
              SizedBox(
                height: math.max(120, constraints.maxHeight - 72),
                child: TextField(
                  controller: _text,
                  autofocus: true,
                  maxLines: null,
                  expands: true,
                  maxLength: 10000,
                  textAlignVertical: TextAlignVertical.top,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(hintText: prompt),
                ),
              ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.lock_outline, size: 16),
                  SizedBox(width: 6),
                  Expanded(child: Text('Private. Never read or analysed by Willow.  💧 +2 water')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}