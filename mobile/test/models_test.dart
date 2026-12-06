import 'package:flutter_test/flutter_test.dart';
import 'package:willow/models/burnout_result.dart';
import 'package:willow/models/garden_state.dart';
import 'package:willow/models/task.dart';
import 'package:willow/models/watering_result.dart';

void main() {
  test('Task parses API JSON with default size', () {
    final t = Task.fromJson({'id': 'a1', 'title': 'Essay', 'dueDate': '2026-11-02', 'status': 'done'});
    expect(t.size, 1);
    expect(t.isDone, isTrue);
    expect(t.priority, 'medium');
  });

  test('WateringResult reads badges', () {
    final r = WateringResult.fromJson({
      'pointsGained': 2,
      'dailyWaterPoints': 6,
      'dailyThreshold': 6,
      'justFullyWatered': true,
      'stageUp': false,
      'stageName': 'Sprout',
      'streakDays': 1,
      'newBadges': [
        {'id': 'first_drop', 'name': 'First Drop', 'description': 'x'}
      ],
    });
    expect(r.justFullyWatered, isTrue);
    expect(r.newBadges.single.name, 'First Drop');
  });

  test('GardenState caps today fill at 1.0', () {
    final g = GardenState.fromJson({
      'dailyWaterPoints': 9,
      'dailyThreshold': 6,
      'dailyActions': {'mood': true, 'sleep': false, 'journal': true, 'tasks': 3},
      'stageProgress': {'current': 'Sprout', 'next': 'Sapling', 'progress': 0.33, 'daysToNext': 2},
    });
    expect(g.todayFill, 1.0);
    expect(g.did('mood'), isTrue);
    expect(g.tasksWateredToday, 3);
    expect(g.nextStageName, 'Sapling');
  });

  test('BurnoutResult reads recommendations', () {
    final b = BurnoutResult.fromJson({
      'riskClassificationCategory': 'high',
      'aggregateWeeklyCbiScore': 80,
      'specificContributingVariables': [
        {'factor': 'sleep_hours', 'label': 'Short sleep', 'message': 'm'}
      ],
      'recommendations': {'tips': ['Rest'], 'showSupportResources': true, 'disclaimer': 'd'},
    });
    expect(b.label, 'High risk');
    expect(b.showSupportResources, isTrue);
    expect(b.factors.single.label, 'Short sleep');
  });
}
