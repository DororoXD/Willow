class AchievementBadge {
  final String id;
  final String name;
  final String description;
  const AchievementBadge({required this.id, required this.name, required this.description});

  factory AchievementBadge.fromJson(Map<String, dynamic> j) => AchievementBadge(
        id: j['id'] as String,
        name: j['name'] as String,
        description: j['description'] as String? ?? '',
      );
}

/// What the API returns after a mood check-in, sleep log, journal entry or task completion.
class WateringResult {
  final int pointsGained;
  final int dailyWaterPoints;
  final int dailyThreshold;
  final bool justFullyWatered;
  final bool stageUp;
  final String stageName;
  final int streakDays;
  final List<AchievementBadge> newBadges;

  const WateringResult({
    required this.pointsGained,
    required this.dailyWaterPoints,
    required this.dailyThreshold,
    required this.justFullyWatered,
    required this.stageUp,
    required this.stageName,
    required this.streakDays,
    required this.newBadges,
  });

  factory WateringResult.fromJson(Map<String, dynamic> j) => WateringResult(
        pointsGained: j['pointsGained'] as int? ?? 0,
        dailyWaterPoints: j['dailyWaterPoints'] as int? ?? 0,
        dailyThreshold: j['dailyThreshold'] as int? ?? 6,
        justFullyWatered: j['justFullyWatered'] as bool? ?? false,
        stageUp: j['stageUp'] as bool? ?? false,
        stageName: j['stageName'] as String? ?? '',
        streakDays: j['streakDays'] as int? ?? 0,
        newBadges: ((j['newBadges'] as List?) ?? [])
            .map((b) => AchievementBadge.fromJson(b as Map<String, dynamic>))
            .toList(),
      );

  static WateringResult? maybe(dynamic j) =>
      j is Map<String, dynamic> ? WateringResult.fromJson(j) : null;
}
