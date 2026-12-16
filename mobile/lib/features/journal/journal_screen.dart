import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../models/journal_entry.dart';
import '../../services/willow_api.dart';
import '../../widgets/common.dart';
import '../../widgets/water_drops.dart';
import '../../widgets/watering_feedback.dart';
import 'journal_editor_screen.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  late Future<List<JournalEntry>> _future = WillowApi.instance.journal();
  bool _searching = false;
  String _query = '';

  void _reload() => setState(() {
        _future = WillowApi.instance.journal();
      });

  Future<void> _write(String prompt) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => JournalEditorScreen(prompt: prompt)));
    _reload();
  }

  Future<void> _delete(JournalEntry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this entry?'),
        content: const Text("This can't be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await WillowApi.instance.deleteJournal(e.id);
      _reload();
    } catch (err) {
      if (mounted) showError(context, err);
    }
  }

  void _read(JournalEntry e, String when) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 32 + MediaQuery.of(sheetContext).padding.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(when, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Text(e.text),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final prompt = JournalEditorScreen.promptForToday();

    return Scaffold(
      appBar: AppBar(leading: const WillowBackButton(), leadingWidth: 64),
      body: FutureBuilder<List<JournalEntry>>(
        future: _future,
        builder: (context, snap) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            Row(
              children: [
                Text('Journal', style: text.headlineMedium),
                const Spacer(),
                RoundIconButton(
                  icon: _searching ? Icons.close_rounded : Icons.search_rounded,
                  size: 38,
                  tooltip: _searching ? 'Close search' : 'Search',
                  onPressed: () => setState(() {
                    _searching = !_searching;
                    _query = '';
                  }),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 14, color: WillowColors.moss),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Only you can read this. Willow never analyses it.',
                    style: TextStyle(color: WillowColors.moss, fontSize: 12.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_searching) ...[
              TextField(
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Search your entries', prefixIcon: Icon(Icons.search_rounded)),
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              ),
              const SizedBox(height: 14),
            ],

            if (!_searching) _PromptCard(prompt: prompt, onWrite: () => _write(prompt)),
            const SizedBox(height: 14),

            if (snap.hasError)
              AsyncView<List<JournalEntry>>(snapshot: snap, onRetry: _reload, builder: (_) => const SizedBox())
            else if (!snap.hasData)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
            else
              ..._entries(snap.data!),
          ],
        ),
      ),
    );
  }

  List<Widget> _entries(List<JournalEntry> all) {
    final entries = _query.isEmpty ? all : all.where((e) => e.text.toLowerCase().contains(_query)).toList();
    if (entries.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Text(
            _query.isEmpty ? 'No entries yet. Tap the pencil to write your first one.' : 'No entries match "$_query".',
            textAlign: TextAlign.center,
            style: const TextStyle(color: WillowColors.moss),
          ),
        ),
      ];
    }
    return [
      for (final e in entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: Colors.white.withValues(alpha: .75),
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _read(e, _when(e)),
              onLongPress: () => _delete(e),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_when(e), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    Text(e.text, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.4)),
                  ],
                ),
              ),
            ),
          ),
        ),
    ];
  }

  static String _when(JournalEntry e) =>
      e.createdAt != null ? DateFormat('EEE, d MMM').format(e.createdAt!) : prettyDate(e.date);
}

class _PromptCard extends StatelessWidget {
  final String prompt;
  final VoidCallback onWrite;
  const _PromptCard({required this.prompt, required this.onWrite});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
      decoration: BoxDecoration(color: WillowColors.forest, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Today's prompt", style: TextStyle(color: WillowColors.sage, fontSize: 12.5)),
          const SizedBox(height: 4),
          Text(
            prompt,
            style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700, height: 1.25),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              WillowTag(
                label: '+2 water',
                icon: Icons.water_drop_outlined,
                color: WillowColors.dew,
                background: WillowColors.dew.withValues(alpha: .15),
              ),
              const Spacer(),
              RoundIconButton(
                icon: Icons.edit_rounded,
                size: 42,
                tooltip: 'Write',
                background: WillowColors.onForest,
                onPressed: onWrite,
              ),
            ],
          ),
        ],
      ),
    );
  }
}