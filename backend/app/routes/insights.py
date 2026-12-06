from flask import Blueprint, current_app, g, jsonify

from .. import repository as repo
from ..auth import require_auth
from ..services import burnout_model
from ..services import gamification_engine as ge
from ..services import insights as ins
from ..services.workload import workload_by_day
from ..utils import date_range, request_date, shift

bp = Blueprint("insights", __name__)


def _week(uid: str, start: str, end: str, logs: list[dict], watered: list[str]) -> dict:
    week_logs = [l for l in logs if start <= l["date"] <= end]
    sleep = [l["sleepHours"] for l in week_logs if l.get("sleepHours") is not None]
    return {
        "avgSleep": ins._mean(sleep),
        "sleepDays": len(sleep),
        "avgMood": ins._mean([l.get("dailyMoodScore") for l in week_logs]),
        "tasksCompleted": repo.tasks_completed_between(uid, start, end),
        "focusSessions": len(repo.focus_between(uid, start, end)),
        "journalEntries": repo.journal_count_between(uid, start, end),
        "wateredDays": sum(1 for d in watered if start <= d <= end),
    }


def build_insights(uid: str, day: str, state: dict | None = None) -> dict:
    capacity = repo.capacity_for(uid)
    start14 = shift(day, -13)
    start7 = shift(day, -6)
    window14 = date_range(start14, day)
    ahead = date_range(day, shift(day, 6))

    logs = repo.wellness_between(uid, start14, day)
    logs7 = [l for l in logs if l["date"] >= start7]
    tasks = repo.list_tasks(uid, shift(day, -30), shift(day, 6))
    focus7 = len(repo.focus_between(uid, start7, day))

    if state is None:
        state, _ = repo.update_gamification(uid, lambda s: (ge.roll_over(s, day), None))
    watered = state.get("wateredDates", [])

    tips = ins.personal_tips(day, ahead, logs7, tasks, capacity, focus7)

    this_week = _week(uid, start7, day, logs, watered)
    last_week = _week(uid, start14, shift(day, -7), logs, watered)
    week_loads = workload_by_day([t for t in tasks if start7 <= t.get("dueDate", "") <= day],
                                 date_range(start7, day), capacity)
    busiest_day = max(week_loads, key=lambda d: week_loads[d]["load"])
    busiest = None
    if week_loads[busiest_day]["load"] > 0:
        busiest = (busiest_day, week_loads[busiest_day]["load"], capacity)
    summary = ins.weekly_summary(start7, day, this_week, last_week, busiest)

    loads14 = workload_by_day([t for t in tasks if start14 <= t.get("dueDate", "") <= day], window14, capacity)
    ratios = {d: v["load"] / capacity for d, v in loads14.items() if v["taskCount"] > 0}
    series = ins.strain_series(window14, logs, ratios)

    last = repo.latest_burnout(uid)
    last_risk = last.get("riskClassificationCategory") if last else None
    projected = None
    if last and last.get("aggregateWeeklyCbiScore") is not None:
        features = repo.burnout_features(uid, day, last["aggregateWeeklyCbiScore"])
        projected = burnout_model.predict(features, current_app.config["MODEL_PATH"])["riskClassificationCategory"]
    warning = ins.early_warning(series, logs, last_risk, projected)

    return {"tips": tips, "summary": summary, "warning": warning}


def personal_tip_messages(uid: str, day: str) -> list[str]:
    start7 = shift(day, -6)
    tips = ins.personal_tips(
        day,
        date_range(day, shift(day, 6)),
        repo.wellness_between(uid, start7, day),
        repo.list_tasks(uid, shift(day, -30), shift(day, 6)),
        repo.capacity_for(uid),
        len(repo.focus_between(uid, start7, day)),
    )
    return [t["message"] for t in tips if t["kind"] != "steady"]


def with_personal_tips(recommendations: dict, messages: list[str], limit: int = 6) -> dict:
    base = recommendations.get("tips", [])
    ordered = base + messages if recommendations.get("riskLevel") == "high" else messages + base
    merged = list(dict.fromkeys(ordered))
    return {**recommendations, "tips": merged[:limit]}


@bp.get("/insights")
@require_auth
def insights():
    return jsonify(build_insights(g.uid, request_date()))
