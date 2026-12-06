import '../core/api_client.dart';
import '../core/cache.dart';
import '../core/dates.dart';
import '../models/burnout_result.dart';
import '../models/dashboard_data.dart';
import '../models/garden_state.dart';
import '../models/journal_entry.dart';
import '../models/task.dart';
import '../models/watering_result.dart';

class WillowApi {
  WillowApi._();
  static final WillowApi instance = WillowApi._();

  final _c = ApiClient.instance;

  Future<Map<String, dynamic>> createProfile({required String name, required String email}) async =>
      (await _c.post('/users/profile', {'name': name, 'email': email})) as Map<String, dynamic>;

  Future<Map<String, dynamic>> getProfile() async =>
      (await _c.get('/users/profile')) as Map<String, dynamic>;

  Future<void> updateProfile({String? name, num? dailyTaskCapacity, bool? onboardingComplete}) =>
      _c.patch('/users/profile', {
        if (name != null) 'name': name,
        if (dailyTaskCapacity != null) 'dailyTaskCapacity': dailyTaskCapacity,
        if (onboardingComplete != null) 'onboardingComplete': onboardingComplete,
      });

  Future<DashboardData> dashboard() async {
    final json = (await _c.get('/dashboard', query: {'date': todayYmd()})) as Map<String, dynamic>;
    await LocalCache.saveRisk(json['risk'] as Map<String, dynamic>?);
    return DashboardData.fromJson(json);
  }

  Future<List<Task>> tasks({String? from, String? to}) async {
    final list = (await _c.get('/tasks', query: {
      if (from != null) 'from': from,
      if (to != null) 'to': to,
    })) as List;
    return list.map((t) => Task.fromJson(t as Map<String, dynamic>)).toList();
  }

  Future<Task> createTask(Task t) async =>
      Task.fromJson((await _c.post('/tasks', t.toJson())) as Map<String, dynamic>);

  Future<void> updateTask(String id, Map<String, dynamic> changes) => _c.patch('/tasks/$id', changes);

  Future<WateringResult?> setTaskDone(String id, bool done) async {
    final res = await _c.patch('/tasks/$id', {'status': done ? 'done' : 'todo', 'date': todayYmd()});
    return WateringResult.maybe((res as Map)['watering']);
  }

  Future<void> deleteTask(String id) => _c.delete('/tasks/$id');

  Future<Map<String, WorkloadDay>> workload(String from, String to) async {
    final json = (await _c.get('/workload', query: {'from': from, 'to': to})) as Map<String, dynamic>;
    return json.map((k, v) => MapEntry(k, WorkloadDay.fromJson(v as Map<String, dynamic>)));
  }

  Future<WateringResult?> logMood(int score) async {
    final res = await _c.post('/wellness/mood', {'dailyMoodScore': score, 'date': todayYmd()});
    return WateringResult.maybe((res as Map)['watering']);
  }

  Future<WateringResult?> logSleep(double hours, int quality) async {
    final res = await _c.post('/wellness/sleep', {
      'sleepHours': hours,
      'sleepQuality': quality,
      'date': todayYmd(),
    });
    return WateringResult.maybe((res as Map)['watering']);
  }

  Future<List<(String, double?)>> sleepWeek() async {
    final now = DateTime.now();
    final days = [for (var i = 6; i >= 0; i--) ymd(now.subtract(Duration(days: i)))];
    final list = (await _c.get('/wellness/logs', query: {'from': days.first, 'date': days.last})) as List;
    final byDay = {
      for (final l in list.cast<Map<String, dynamic>>())
        l['date'] as String: (l['sleepHours'] as num?)?.toDouble(),
    };
    return [for (final d in days) (d, byDay[d])];
  }

  Future<Map<String, dynamic>> wellnessToday() async =>
      (await _c.get('/wellness/today', query: {'date': todayYmd()})) as Map<String, dynamic>;

  Future<List<JournalEntry>> journal() async {
    final list = (await _c.get('/journal')) as List;
    return list.map((e) => JournalEntry.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<WateringResult?> addJournal(String text) async {
    final res = await _c.post('/journal', {'text': text, 'date': todayYmd()});
    return WateringResult.maybe((res as Map)['watering']);
  }

  Future<void> deleteJournal(String id) => _c.delete('/journal/$id');

  Future<Map<String, dynamic>> cbiQuestions() async =>
      (await _c.get('/assessment/cbi/questions')) as Map<String, dynamic>;

  Future<BurnoutResult> submitCbi(List<int> answers) async {
    final json = (await _c.post('/assessment/cbi', {'answers': answers, 'date': todayYmd()}))
        as Map<String, dynamic>;
    await LocalCache.saveRisk(json);
    return BurnoutResult.fromJson(json);
  }

  Future<BurnoutResult> latestRisk() async {
    try {
      final json = (await _c.get('/burnout/latest')) as Map<String, dynamic>;
      if (json['riskClassificationCategory'] == null) return BurnoutResult.unknown;
      await LocalCache.saveRisk(json);
      return BurnoutResult.fromJson(json);
    } on ApiException {
      final cached = await LocalCache.loadRisk();
      return cached == null ? BurnoutResult.unknown : BurnoutResult.fromJson(cached, fromCache: true);
    }
  }

  Future<List<AchievementBadge>> finishFocusSession({String? taskId, required int minutes}) async {
    final res = await _c.post('/pomodoro/sessions', {
      'taskId': taskId,
      'durationMinutes': minutes,
      'date': todayYmd(),
    }) as Map<String, dynamic>;
    return ((res['newBadges'] as List?) ?? [])
        .map((b) => AchievementBadge.fromJson(b as Map<String, dynamic>))
        .toList();
  }

  Future<GardenState> garden() async => GardenState.fromJson(
      (await _c.get('/gamification/state', query: {'date': todayYmd()})) as Map<String, dynamic>);
}