"""Calendar colour flags from the rule-based workload capacity check (FR-02, FR-13)."""
from flask import Blueprint, g, jsonify, request

from .. import repository as repo
from ..auth import require_auth
from ..errors import ApiError
from ..services.workload import workload_by_day
from ..utils import date_range, parse_date, request_date, shift

bp = Blueprint("workload", __name__)


@bp.get("/workload")
@require_auth
def workload():
    start = request.args.get("from")
    end = request.args.get("to")
    start = parse_date(start, "from") if start else request_date()
    end = parse_date(end, "to") if end else shift(start, 41)
    days = date_range(start, end)
    if len(days) > 93:
        raise ApiError("Range too large (max 93 days)")
    tasks = repo.list_tasks(g.uid, start, end)
    return jsonify(workload_by_day(tasks, days, repo.capacity_for(g.uid)))
