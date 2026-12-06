"""Pomodoro focus sessions (FR-12). Finished sessions are stored as productivity data."""
from flask import Blueprint, g, jsonify, request

from .. import repository as repo
from ..auth import require_auth
from ..services import gamification_engine as ge
from ..utils import body_json, now_utc, parse_date, request_date, require_int, serialize, shift

bp = Blueprint("pomodoro", __name__)


@bp.post("/pomodoro/sessions")
@require_auth
def finish_session():
    body = body_json()
    day = request_date(body)
    minutes = require_int(body, "durationMinutes", 1, 180)
    session = repo.add_focus_session({
        "userId": g.uid,
        "taskId": body.get("taskId"),
        "durationMinutes": minutes,
        "date": day,
        "completedAt": now_utc(),
    })
    _, new_badges = repo.update_gamification(g.uid, lambda s: ge.record_focus_session(s, day))
    return jsonify({
        "session": serialize(session),
        "newBadges": [{"id": b, **ge.BADGES[b]} for b in new_badges],
    }), 201


@bp.get("/pomodoro/sessions")
@require_auth
def list_sessions():
    end = request_date()
    start = request.args.get("from")
    start = parse_date(start, "from") if start else shift(end, -6)
    return jsonify([serialize(s) for s in repo.focus_between(g.uid, start, end)])
