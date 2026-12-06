class JournalEntry {
  final String id;
  final String date;
  final String text;
  final DateTime? createdAt;

  const JournalEntry({required this.id, required this.date, required this.text, this.createdAt});

  factory JournalEntry.fromJson(Map<String, dynamic> j) => JournalEntry(
        id: j['id'] as String,
        date: j['date'] as String,
        text: j['text'] as String? ?? '',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '')?.toLocal(),
      );
}
