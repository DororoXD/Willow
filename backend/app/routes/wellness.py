"""Daily mood check-in (FR-03) and sleep logging (FR-04). Each waters the tree with 2 pts once a day."""
from flask import Blueprint, g, jsonify, request

from .. import repository as repo
from ..auth import require_auth
from ..utils import body_json, parse_date, request_date, require_float, require_int, serialize, shift

bp = Blueprint("wellness", __name__)


@bp.post("/wellness/mood")
@require_auth
def mood_checkin():
    body = body_json()
    day = request_date(body)
    score = require_int(body, "dailyMoodScore", 1, 5)  # "How are you feeling today?" 1-5
    log = repo.upsert_wellness(g.uid, day, {"dailyMoodScore": score})
    return jsonify({"log": serialize(log), "watering": repo.water(g.uid, "mood", day)})


@bp.post("/wellness/sleep")
@require_auth
def sleep_log():
    body = body_json()
    day = request_date(body)
    hours = require_float(body, "sleepHours", 0, 24)
    quality = require_int(body, "sleepQuality", 1, 5)
    log = repo.upsert_wellness(g.uid, day, {"sleepHours": hours, "sleepQuality": quality})
    return jsonify({"log": serialize(log), "watering": repo.water(g.uid, "sleep", day)})


@bp.get("/wellness/today")
@require_auth
def today():
    day = request_date()
    return jsonify(serialize(repo.get_wellness(g.uid, day) or {"date": day}))


@bp.get("/wellness/logs")
@require_auth
def logs():
    end = request_date()
    start = request.args.get("from")
    start = parse_date(start, "from") if start else shift(end, -13)
    return jsonify([serialize(l) for l in repo.wellness_between(g.uid, start, end)])
