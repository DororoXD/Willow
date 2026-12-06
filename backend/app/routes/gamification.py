"""Tree garden screen data (FR-06, FR-07)."""
from flask import Blueprint, g, jsonify

from .. import repository as repo
from ..auth import require_auth
from ..services import gamification_engine as ge
from ..utils import request_date

bp = Blueprint("gamification", __name__)


def garden_payload(uid: str, day: str) -> dict:
    # Rolling over on read applies streak resets / leaf thinning even if the user did nothing today.
    state, _ = repo.update_gamification(uid, lambda s: (ge.roll_over(s, day), None))
    view = ge.public_view(state)
    view["weeklyChallenges"] = ge.challenge_progress(repo.iso_week(day), repo.weekly_stats(uid, day, state))
    return view


@bp.get("/gamification/state")
@require_auth
def state():
    return jsonify(garden_payload(g.uid, request_date()))
