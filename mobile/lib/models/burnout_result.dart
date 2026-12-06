class ContributingFactor {
  final String factor;
  final String label;
  final String message;
  const ContributingFactor({required this.factor, required this.label, required this.message});

  factory ContributingFactor.fromJson(Map<String, dynamic> j) => ContributingFactor(
        factor: j['factor'] as String? ?? '',
        label: j['label'] as String? ?? '',
        message: j['message'] as String? ?? '',
      );
}

class BurnoutResult {
  final String? riskLevel; // low | moderate | high | null (no CBI yet)
  final double? cbiScore;
  final String? date;
  final List<ContributingFactor> factors;
  final List<String> tips;
  final bool showSupportResources;
  final String disclaimer;
  final bool fromCache;

  const BurnoutResult({
    required this.riskLevel,
    this.cbiScore,
    this.date,
    this.factors = const [],
    this.tips = const [],
    this.showSupportResources = false,
    this.disclaimer = 'Willow is a self-awareness tool and does not provide a clinical diagnosis.',
    this.fromCache = false,
  });

  static const unknown = BurnoutResult(riskLevel: null);

  String get label => switch (riskLevel) {
        'low' => 'Low risk',
        'moderate' => 'Moderate risk',
        'high' => 'High risk',
        _ => 'Not assessed yet',
      };

  factory BurnoutResult.fromJson(Map<String, dynamic> j, {bool fromCache = false}) {
    final recs = (j['recommendations'] as Map?)?.cast<String, dynamic>() ?? {};
    return BurnoutResult(
      riskLevel: j['riskClassificationCategory'] as String?,
      cbiScore: (j['aggregateWeeklyCbiScore'] as num?)?.toDouble(),
      date: j['date'] as String?,
      factors: ((j['specificContributingVariables'] as List?) ?? [])
          .map((f) => ContributingFactor.fromJson(f as Map<String, dynamic>))
          .toList(),
      tips: ((recs['tips'] as List?) ?? []).cast<String>(),
      showSupportResources: recs['showSupportResources'] as bool? ?? false,
      disclaimer: recs['disclaimer'] as String? ??
          'Willow is a self-awareness tool and does not provide a clinical diagnosis.',
      fromCache: fromCache,
    );
  }
}
