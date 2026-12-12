"""Burnout risk dashboard data (FR-08, FR-09)."""
from flask import Blueprint, g, jsonify

from .. import repository as repo
from ..auth import require_auth
from ..services.recommendations import recommend
from ..utils import request_date, serialize
from .assessment import run_prediction
from .insights import personal_tip_messages, with_personal_tips

bp = Blueprint("burnout", __name__)


@bp.get("/burnout/latest")
@require_auth
def latest():
    record = repo.latest_burnout(g.uid)
    if not record:
        return jsonify({"riskClassificationCategory": None, "message": "Complete your weekly check-in to see your risk level."})
    record["recommendations"] = with_personal_tips(
        recommend(record["riskClassificationCategory"], record.get("specificContributingVariables", [])),
        personal_tip_messages(g.uid, request_date()),
    )
    return jsonify(serialize(record))


@bp.post("/burnout/recalculate")
@require_auth
def recalculate():
    """Re-run the model with this week's latest sleep/workload data and the last CBI score."""
    last = repo.latest_burnout(g.uid)
    if not last:
        return jsonify({"riskClassificationCategory": None, "message": "No CBI score yet."})
    return jsonify(serialize(run_prediction(g.uid, request_date(), last["aggregateWeeklyCbiScore"])))
