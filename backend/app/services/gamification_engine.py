"""Tree-watering gamification engine (Proposal Section 3.5.1, FR-06, FR-07).

Pure functions over a plain dict so they can be unit-tested without Firestore.

Rules from the proposal:
  * mood check-in = 2 pts, sleep log = 2 pts, journal entry = 2 pts (each once per day)
  * each completed task = 1 pt, capped at 3 pts per day
  * the tree is fully watered for the day at 6 pts
  * every fully watered day adds 1 to waterLevel; enough water moves the tree to a new stage
  * consecutive fully watered days build a streak and unlock badges
  * neglect never resets progress: past the sprout stage, leaves thin after 2+ missed days;
    a sprout simply stays a sprout
"""
from datetime import date

POINTS = {"mood": 2, "sleep": 2, "journal": 2}
TASK_POINTS = 1
TASK_DAILY_CAP = 3
DAILY_THRESHOLD = 6

# (stage name, fully watered days needed to reach it)
STAGES = [
    ("Sprout", 0),
    ("Sapling", 3),
    ("Young Willow", 7),
    ("Growing Young Willow", 10),
    ("Mature Willow", 14),
    ("Grand Willow", 30),
]

MIN_LEAF_HEALTH = 0.3
LEAF_LOSS_PER_DAY = 0.15

BADGES = {
    "first_drop": {"name": "First Drop", "description": "Fully water your willow for the first time."},
    "green_thumb": {"name": "Green Thumb", "description": "Fully water your willow 7 days in a row."},
    "deep_roots": {"name": "Deep Roots", "description": "Fully water your willow 30 days in a row."},
    "focus_master": {"name": "Focus Master", "description": "Complete 20 Pomodoro focus sessions."},
    "reflective_mind": {"name": "Reflective Mind", "description": "Write in your journal on 10 different days."},
    "well_rested": {"name": "Well Rested", "description": "Log your sleep on 14 different days."},
    "grand_willow": {"name": "Grand Willow", "description": "Grow your willow to its final stage."},
}

# Fixed, pre-written weekly challenges (FR-07). Three are shown each week, rotating by ISO week.
WEEKLY_CHALLENGES = [
    {"id": "mood_5", "title": "Check in with your mood on 5 days", "metric": "moodDays", "target": 5},
    {"id": "sleep_5", "title": "Log your sleep on 5 days", "metric": "sleepDays", "target": 5},
    {"id": "journal_3", "title": "Write 3 journal entries", "metric": "journalEntries", "target": 3},
    {"id": "tasks_10", "title": "Complete 10 tasks", "metric": "tasksCompleted", "target": 10},
    {"id": "focus_5", "title": "Finish 5 focus sessions", "metric": "focusSessions", "target": 5},
    {"id": "water_4", "title": "Fully water your willow on 4 days", "metric": "wateredDays", "target": 4},
    {"id": "sleep7_3", "title": "Sleep 7+ hours on 3 nights", "metric": "goodSleepNights", "target": 3},
]


def default_state() -> dict:
    return {
        "streakDays": 0,
        "longestStreak": 0,
        "waterLevel": 0,  # total fully watered days
        "dailyWaterPoints": 0,
        "dailyDate": None,
        "dailyActions": {"mood": False, "sleep": False, "journal": False, "tasks": 0},
        "lastWateredDate": None,
        "wateredDates": [],  # last 14 fully watered days (for weekly challenges)
        "treeStage": 0,
        "leafHealth": 1.0,
        "achievementBadges": [],
        "counters": {
            "moodDays": 0,
            "sleepDays": 0,
            "journalDays": 0,
            "tasksCompleted": 0,
            "focusSessions": 0,
        },
    }


def _days_between(a: str, b: str) -> int:
    return (date.fromisoformat(b) - date.fromisoformat(a)).days


def stage_for(water_level: int) -> int:
    stage = 0
    for i, (_, needed) in enumerate(STAGES):
        if water_level >= needed:
            stage = i
    return stage


def roll_over(state: dict, today: str) -> dict:
    """Move the state forward to `today`: reset daily counters and apply neglect."""
    state = {**default_state(), **state}
    state["treeStage"] = stage_for(state["waterLevel"])
    if state.get("dailyDate") == today:
        return state

    last = state.get("lastWateredDate")
    if last:
        gap = _days_between(last, today)
        if gap > 1:
            state["streakDays"] = 0
        missed = gap - 1
        if state["treeStage"] > 0 and missed >= 2:
            thinned = 1.0 - LEAF_LOSS_PER_DAY * (missed - 1)
            state["leafHealth"] = round(max(MIN_LEAF_HEALTH, thinned), 2)

    state["dailyDate"] = today
    state["dailyWaterPoints"] = 0
    state["dailyActions"] = {"mood": False, "sleep": False, "journal": False, "tasks": 0}
    return state


def check_badges(state: dict) -> list[str]:
    """Award any badges the user now qualifies for. Returns the newly earned badge ids."""
    c = state["counters"]
    earned = set(state["achievementBadges"])
    rules = {
        "first_drop": state["waterLevel"] >= 1,
        "green_thumb": state["streakDays"] >= 7,
        "deep_roots": state["streakDays"] >= 30,
        "focus_master": c["focusSessions"] >= 20,
        "reflective_mind": c["journalDays"] >= 10,
        "well_rested": c["sleepDays"] >= 14,
        "grand_willow": state["treeStage"] == len(STAGES) - 1,
    }
    new = [b for b, ok in rules.items() if ok and b not in earned]
    state["achievementBadges"] = list(state["achievementBadges"]) + new
    return new


def _complete_day(state: dict, today: str) -> bool:
    last = state.get("lastWateredDate")
    if last and _days_between(last, today) == 1:
        state["streakDays"] += 1
    else:
        state["streakDays"] = 1
    state["longestStreak"] = max(state["longestStreak"], state["streakDays"])
    state["lastWateredDate"] = today
    state["wateredDates"] = (list(state["wateredDates"]) + [today])[-14:]
    state["waterLevel"] += 1
    state["leafHealth"] = 1.0  # watering again brings the leaves back
    old_stage = state["treeStage"]
    state["treeStage"] = stage_for(state["waterLevel"])
    return state["treeStage"] > old_stage


def record_action(state: dict, action: str, today: str) -> tuple[dict, dict]:
    """Apply one watering action. action is 'mood', 'sleep', 'journal' or 'task'."""
    state = roll_over(state, today)
    acts = state["dailyActions"]
    counters = state["counters"]
    gained = 0

    if action in POINTS:
        if not acts[action]:
            acts[action] = True
            gained = POINTS[action]
            counters[f"{action}Days"] += 1
    elif action == "task":
        counters["tasksCompleted"] += 1
        if acts["tasks"] < TASK_DAILY_CAP:
            acts["tasks"] += 1
            gained = TASK_POINTS
    else:
        raise ValueError(f"Unknown watering action: {action}")

    was_full = state["dailyWaterPoints"] >= DAILY_THRESHOLD
    state["dailyWaterPoints"] += gained
    just_full = not was_full and state["dailyWaterPoints"] >= DAILY_THRESHOLD
    stage_up = _complete_day(state, today) if just_full else False
    new_badges = check_badges(state)

    return state, {
        "action": action,
        "pointsGained": gained,
        "dailyWaterPoints": state["dailyWaterPoints"],
        "dailyThreshold": DAILY_THRESHOLD,
        "fullyWatered": state["dailyWaterPoints"] >= DAILY_THRESHOLD,
        "justFullyWatered": just_full,
        "stageUp": stage_up,
        "treeStage": state["treeStage"],
        "stageName": STAGES[state["treeStage"]][0],
        "streakDays": state["streakDays"],
        "newBadges": [{"id": b, **BADGES[b]} for b in new_badges],
    }


def record_focus_session(state: dict, today: str) -> tuple[dict, list[str]]:
    state = roll_over(state, today)
    state["counters"]["focusSessions"] += 1
    return state, check_badges(state)


def stage_progress(state: dict) -> dict:
    stage = state["treeStage"]
    current_needed = STAGES[stage][1]
    if stage == len(STAGES) - 1:
        return {"current": STAGES[stage][0], "next": None, "progress": 1.0, "daysToNext": 0}
    next_needed = STAGES[stage + 1][1]
    span = next_needed - current_needed
    return {
        "current": STAGES[stage][0],
        "next": STAGES[stage + 1][0],
        "progress": round((state["waterLevel"] - current_needed) / span, 2),
        "daysToNext": next_needed - state["waterLevel"],
    }


def challenges_for_week(iso_week: int) -> list[dict]:
    n = len(WEEKLY_CHALLENGES)
    return [WEEKLY_CHALLENGES[(iso_week * 3 + i) % n] for i in range(3)]


def challenge_progress(iso_week: int, week_stats: dict) -> list[dict]:
    out = []
    for ch in challenges_for_week(iso_week):
        value = week_stats.get(ch["metric"], 0)
        out.append({**ch, "value": min(value, ch["target"]), "completed": value >= ch["target"]})
    return out


def public_view(state: dict) -> dict:
    """What the app's garden screen needs."""
    return {
        "streakDays": state["streakDays"],
        "longestStreak": state["longestStreak"],
        "waterLevel": state["waterLevel"],
        "dailyWaterPoints": state["dailyWaterPoints"],
        "dailyThreshold": DAILY_THRESHOLD,
        "dailyActions": state["dailyActions"],
        "treeStage": state["treeStage"],
        "stageName": STAGES[state["treeStage"]][0],
        "stageCount": len(STAGES),
        "stageProgress": stage_progress(state),
        "leafHealth": state["leafHealth"],
        "achievementBadges": [{"id": b, **BADGES[b]} for b in state["achievementBadges"] if b in BADGES],
        "allBadges": [{"id": k, **v} for k, v in BADGES.items()],
        "counters": state["counters"],
    }
