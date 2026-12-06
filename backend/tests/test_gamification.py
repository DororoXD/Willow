"""Unit tests for the watering rules (Proposal TC-03, TC-04, TC-05, TC-12)."""
from app.services import gamification_engine as ge

DAY = "2026-11-02"


def water_all(state, day, tasks=0, mood=True, sleep=True, journal=True):
    for action, on in (("mood", mood), ("sleep", sleep), ("journal", journal)):
        if on:
            state, _ = ge.record_action(state, action, day)
    for _ in range(tasks):
        state, _ = ge.record_action(state, "task", day)
    return state


def test_tiered_points_and_threshold_tc03():
    s = ge.default_state()
    s, r = ge.record_action(s, "mood", DAY)
    assert r["pointsGained"] == 2
    s, r = ge.record_action(s, "sleep", DAY)
    assert r["pointsGained"] == 2 and not r["fullyWatered"]
    s, r = ge.record_action(s, "task", DAY)
    s, r = ge.record_action(s, "task", DAY)
    assert r["fullyWatered"] and r["justFullyWatered"]  # 2+2+1+1 = 6
    s, r = ge.record_action(s, "journal", DAY)
    assert r["dailyWaterPoints"] == 8 and not r["justFullyWatered"]


def test_tasks_capped_at_three_points():
    s = ge.default_state()
    for _ in range(6):
        s, r = ge.record_action(s, "task", DAY)
    assert s["dailyWaterPoints"] == 3
    assert s["counters"]["tasksCompleted"] == 6
    assert not r["fullyWatered"]


def test_repeat_action_gives_no_extra_points():
    s = ge.default_state()
    s, _ = ge.record_action(s, "mood", DAY)
    s, r = ge.record_action(s, "mood", DAY)
    assert r["pointsGained"] == 0


def test_rest_day_three_wellness_actions_is_full():
    s = water_all(ge.default_state(), DAY)
    assert s["dailyWaterPoints"] == 6 and s["waterLevel"] == 1


def test_growth_and_streak_tc04():
    s = ge.default_state()
    for i in range(3):
        s = water_all(s, f"2026-11-0{i + 1}")
    assert s["streakDays"] == 3
    assert ge.STAGES[s["treeStage"]][0] == "Sapling"
    assert "first_drop" in s["achievementBadges"]


def test_streak_breaks_after_missed_day():
    s = water_all(ge.default_state(), "2026-11-01")
    s = water_all(s, "2026-11-03")
    assert s["streakDays"] == 1


def test_neglect_thins_leaves_without_reset_tc05():
    s = ge.default_state()
    for i in range(3):
        s = water_all(s, f"2026-11-0{i + 1}")
    stage, level = s["treeStage"], s["waterLevel"]
    s = ge.roll_over(s, "2026-11-08")  # 4 missed days
    assert s["leafHealth"] < 1.0
    assert s["treeStage"] == stage and s["waterLevel"] == level
    s = water_all(s, "2026-11-08")
    assert s["leafHealth"] == 1.0


def test_sprout_stays_sprout_when_neglected():
    s = water_all(ge.default_state(), "2026-11-01")
    s = ge.roll_over(s, "2026-11-10")
    assert s["treeStage"] == 0 and s["leafHealth"] == 1.0


def test_green_thumb_after_seven_days():
    s = ge.default_state()
    for i in range(7):
        s = water_all(s, f"2026-11-{i + 1:02d}")
    assert "green_thumb" in s["achievementBadges"]


def test_weekly_challenges_rotate():
    assert ge.challenges_for_week(1) != ge.challenges_for_week(2)
    assert len(ge.challenges_for_week(10)) == 3
