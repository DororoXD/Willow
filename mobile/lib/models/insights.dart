class PersonalTip {
  final String kind;
  final String icon;
  final String title;
  final String message;
  const PersonalTip({required this.kind, required this.icon, required this.title, required this.message});

  factory PersonalTip.fromJson(Map<String, dynamic> j) => PersonalTip(
        kind: j['kind'] as String? ?? '',
        icon: j['icon'] as String? ?? 'leaf',
        title: j['title'] as String? ?? '',
        message: j['message'] as String? ?? '',
      );
}

class SummaryStat {
  final String key;
  final String label;
  final String unit;
  final double? value;
  final double? change;
  final bool? better;
  const SummaryStat({
    required this.key,
    required this.label,
    required this.unit,
    this.value,
    this.change,
    this.better,
  });

  factory SummaryStat.fromJson(Map<String, dynamic> j) => SummaryStat(
        key: j['key'] as String? ?? '',
        label: j['label'] as String? ?? '',
        unit: j['unit'] as String? ?? '',
        value: (j['value'] as num?)?.toDouble(),
        change: (j['change'] as num?)?.toDouble(),
        better: j['better'] as bool?,
      );
}

class WeeklySummary {
  final String headline;
  final List<SummaryStat> stats;
  final List<String> notes;
  const WeeklySummary({required this.headline, required this.stats, required this.notes});

  factory WeeklySummary.fromJson(Map<String, dynamic> j) => WeeklySummary(
        headline: j['headline'] as String? ?? '',
        stats: ((j['stats'] as List?) ?? []).map((s) => SummaryStat.fromJson(s as Map<String, dynamic>)).toList(),
        notes: ((j['notes'] as List?) ?? []).cast<String>(),
      );
}

class EarlyWarning {
  final String level;
  final String title;
  final String message;
  final List<String> signals;
  final String? projectedRisk;
  const EarlyWarning({
    required this.level,
    required this.title,
    required this.message,
    required this.signals,
    this.projectedRisk,
  });

  bool get show => level == 'watch' || level == 'warning';

  factory EarlyWarning.fromJson(Map<String, dynamic> j) => EarlyWarning(
        level: j['level'] as String? ?? 'none',
        title: j['title'] as String? ?? '',
        message: j['message'] as String? ?? '',
        signals: ((j['signals'] as List?) ?? []).cast<String>(),
        projectedRisk: j['projectedRisk'] as String?,
      );
}

class Insights {
  final List<PersonalTip> tips;
  final WeeklySummary? summary;
  final EarlyWarning? warning;
  const Insights({this.tips = const [], this.summary, this.warning});

  static const empty = Insights();

  factory Insights.fromJson(Map<String, dynamic>? j) {
    if (j == null) return empty;
    return Insights(
      tips: ((j['tips'] as List?) ?? []).map((t) => PersonalTip.fromJson(t as Map<String, dynamic>)).toList(),
      summary: j['summary'] == null ? null : WeeklySummary.fromJson(j['summary'] as Map<String, dynamic>),
      warning: j['warning'] == null ? null : EarlyWarning.fromJson(j['warning'] as Map<String, dynamic>),
    );
  }
}