"""Home dashboard: risk level + today's tasks + tree + trend insights in one call (Section 3.6)."""
from flask import Blueprint, g, jsonify, request

from .. import repository as repo
from ..auth import require_auth
from ..services import gamification_engine as ge
from ..services.recommendations import recommend
from ..services.trends import detect_trends
from ..services.workload import workload_by_day
from .insights import build_insights, with_personal_tips
from ..utils import date_range, request_date, serialize, shift

bp = Blueprint("dashboard", __name__)


def _trends(uid: str, day: str, days: int = 14) -> dict:
    start = shift(day, -(days - 1))
    window = date_range(start, day)
    logs = repo.wellness_between(uid, start, day)
    loads = workload_by_day(repo.list_tasks(uid, start, day), window, repo.capacity_for(uid))
    return detect_trends(logs, loads, window)


@bp.get("/trends")
@require_auth
def trends():
    days = min(max(int(request.args.get("days", 14)), 4), 60)
    return jsonify(_trends(g.uid, request_date(), days))


@bp.get("/dashboard")
@require_auth
def dashboard():
    day = request_date()
    profile = repo.get_profile(g.uid) or {}
    capacity = float(profile.get("dailyTaskCapacity") or repo.DEFAULT_CAPACITY)

    today_tasks = repo.list_tasks(g.uid, day, day)
    workload_today = workload_by_day(today_tasks, [day], capacity)[day]

    state, _ = repo.update_gamification(g.uid, lambda s: (ge.roll_over(s, day), None))

    risk = repo.latest_burnout(g.uid)
    insights = build_insights(g.uid, day, state)
    if risk:
        risk = serialize(risk)
        risk["recommendations"] = with_personal_tips(
            recommend(risk["riskClassificationCategory"], risk.get("specificContributingVariables", [])),
            [t["message"] for t in insights["tips"] if t["kind"] != "steady"],
        )

    return jsonify({
        "name": profile.get("name"),
        "onboardingComplete": profile.get("onboardingComplete", False),
        "risk": risk,
        "todayTasks": [serialize(t) for t in today_tasks],
        "workloadToday": workload_today,
        "garden": ge.public_view(state),
        "trendInsights": _trends(g.uid, day)["insights"],
        "insights": insights,
    })
