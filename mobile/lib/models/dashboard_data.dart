import 'burnout_result.dart';
import 'garden_state.dart';
import 'insights.dart';
import 'task.dart';

class TrendInsight {
  final String metric;
  final String direction;
  final String severity; // warning | positive
  final String message;
  const TrendInsight({required this.metric, required this.direction, required this.severity, required this.message});

  factory TrendInsight.fromJson(Map<String, dynamic> j) => TrendInsight(
        metric: j['metric'] as String? ?? '',
        direction: j['direction'] as String? ?? '',
        severity: j['severity'] as String? ?? 'warning',
        message: j['message'] as String? ?? '',
      );
}

class WorkloadDay {
  final double load;
  final double capacity;
  final int taskCount;
  final String flag; // green | amber | red
  const WorkloadDay({required this.load, required this.capacity, required this.taskCount, required this.flag});

  factory WorkloadDay.fromJson(Map<String, dynamic> j) => WorkloadDay(
        load: (j['load'] as num?)?.toDouble() ?? 0,
        capacity: (j['capacity'] as num?)?.toDouble() ?? 5,
        taskCount: j['taskCount'] as int? ?? 0,
        flag: j['flag'] as String? ?? 'green',
      );
}

class DashboardData {
  final String? name;
  final bool onboardingComplete;
  final BurnoutResult risk;
  final List<Task> todayTasks;
  final WorkloadDay workloadToday;
  final GardenState garden;
  final List<TrendInsight> insights;
  final Insights personal;

  const DashboardData({
    required this.name,
    required this.onboardingComplete,
    required this.risk,
    required this.todayTasks,
    required this.workloadToday,
    required this.garden,
    required this.insights,
    this.personal = Insights.empty,
  });

  factory DashboardData.fromJson(Map<String, dynamic> j) => DashboardData(
        name: j['name'] as String?,
        onboardingComplete: j['onboardingComplete'] as bool? ?? false,
        risk: j['risk'] == null
            ? BurnoutResult.unknown
            : BurnoutResult.fromJson(j['risk'] as Map<String, dynamic>),
        todayTasks: ((j['todayTasks'] as List?) ?? [])
            .map((t) => Task.fromJson(t as Map<String, dynamic>))
            .toList(),
        workloadToday: WorkloadDay.fromJson((j['workloadToday'] as Map).cast<String, dynamic>()),
        garden: GardenState.fromJson((j['garden'] as Map).cast<String, dynamic>()),
        insights: ((j['trendInsights'] as List?) ?? [])
            .map((i) => TrendInsight.fromJson(i as Map<String, dynamic>))
            .toList(),
        personal: Insights.fromJson(j['insights'] as Map<String, dynamic>?),
      );
}
