import 'watering_result.dart';

class WeeklyChallenge {
  final String id;
  final String title;
  final int value;
  final int target;
  final bool completed;

  const WeeklyChallenge({
    required this.id,
    required this.title,
    required this.value,
    required this.target,
    required this.completed,
  });

  factory WeeklyChallenge.fromJson(Map<String, dynamic> j) => WeeklyChallenge(
        id: j['id'] as String,
        title: j['title'] as String,
        value: j['value'] as int? ?? 0,
        target: j['target'] as int? ?? 1,
        completed: j['completed'] as bool? ?? false,
      );
}

/// Mirrors gamificationState (Proposal Table 3.4) as returned by /gamification/state.
class GardenState {
  final int streakDays;
  final int longestStreak;
  final int waterLevel;
  final int dailyWaterPoints;
  final int dailyThreshold;
  final Map<String, dynamic> dailyActions;
  final int treeStage;
  final int stageCount;
  final String stageName;
  final String? nextStageName;
  final double stageProgress;
  final int daysToNext;
  final double leafHealth;
  final List<AchievementBadge> earnedBadges;
  final List<AchievementBadge> allBadges;
  final List<WeeklyChallenge> challenges;

  const GardenState({
    required this.streakDays,
    required this.longestStreak,
    required this.waterLevel,
    required this.dailyWaterPoints,
    required this.dailyThreshold,
    required this.dailyActions,
    required this.treeStage,
    required this.stageCount,
    required this.stageName,
    required this.nextStageName,
    required this.stageProgress,
    required this.daysToNext,
    required this.leafHealth,
    required this.earnedBadges,
    required this.allBadges,
    required this.challenges,
  });

  double get todayFill => (dailyWaterPoints / dailyThreshold).clamp(0.0, 1.0);
  bool get fullyWateredToday => dailyWaterPoints >= dailyThreshold;

  bool did(String action) => dailyActions[action] == true;
  int get tasksWateredToday => dailyActions['tasks'] as int? ?? 0;

  factory GardenState.fromJson(Map<String, dynamic> j) {
    final progress = (j['stageProgress'] as Map?) ?? {};
    List<AchievementBadge> badges(dynamic list) => ((list as List?) ?? [])
        .map((b) => AchievementBadge.fromJson(b as Map<String, dynamic>))
        .toList();
    return GardenState(
      streakDays: j['streakDays'] as int? ?? 0,
      longestStreak: j['longestStreak'] as int? ?? 0,
      waterLevel: j['waterLevel'] as int? ?? 0,
      dailyWaterPoints: j['dailyWaterPoints'] as int? ?? 0,
      dailyThreshold: j['dailyThreshold'] as int? ?? 6,
      dailyActions: (j['dailyActions'] as Map?)?.cast<String, dynamic>() ?? {},
      treeStage: j['treeStage'] as int? ?? 0,
      stageCount: j['stageCount'] as int? ?? 6,
      stageName: j['stageName'] as String? ?? 'Sprout',
      nextStageName: progress['next'] as String?,
      stageProgress: (progress['progress'] as num?)?.toDouble() ?? 0,
      daysToNext: progress['daysToNext'] as int? ?? 0,
      leafHealth: (j['leafHealth'] as num?)?.toDouble() ?? 1,
      earnedBadges: badges(j['achievementBadges']),
      allBadges: badges(j['allBadges']),
      challenges: ((j['weeklyChallenges'] as List?) ?? [])
          .map((c) => WeeklyChallenge.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }
}
