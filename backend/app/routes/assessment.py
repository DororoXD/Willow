"""Weekly CBI-based wellness assessment (FR-15) -> burnout risk classification (FR-08)."""
from flask import Blueprint, current_app, g, jsonify

from .. import repository as repo
from ..auth import require_auth
from ..errors import ApiError
from ..services import burnout_model, cbi
from ..services.recommendations import recommend
from .insights import personal_tip_messages, with_personal_tips
from ..utils import body_json, now_utc, request_date, serialize

bp = Blueprint("assessment", __name__)


@bp.get("/assessment/cbi/questions")
@require_auth
def questions():
    return jsonify({"questions": cbi.QUESTIONS, "scale": cbi.SCALE})


def run_prediction(uid: str, day: str, cbi_score: float) -> dict:
    features = repo.burnout_features(uid, day, cbi_score)
    result = burnout_model.predict(features, current_app.config["MODEL_PATH"])
    record = repo.add_burnout_score({
        "userId": uid,
        "date": day,
        "entryTimestamp": now_utc(),
        "aggregateWeeklyCbiScore": cbi_score,
        "cbiBand": cbi.band(cbi_score),
        **result,
    })
    record["recommendations"] = with_personal_tips(
        recommend(result["riskClassificationCategory"], result["specificContributingVariables"]),
        personal_tip_messages(uid, day),
    )
    return record


@bp.post("/assessment/cbi")
@require_auth
def submit():
    body = body_json()
    try:
        score = cbi.score(body.get("answers"))
    except ValueError as e:
        raise ApiError(str(e))
    day = request_date(body)
    return jsonify(serialize(run_prediction(g.uid, day, score))), 201
