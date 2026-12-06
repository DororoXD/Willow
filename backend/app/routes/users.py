from flask import Blueprint, g, jsonify

from .. import repository as repo
from ..auth import require_auth
from ..errors import ApiError
from ..utils import body_json, now_utc, serialize

bp = Blueprint("users", __name__)


def _clean(data: dict) -> dict:
    out = {}
    if "name" in data:
        name = str(data["name"]).strip()
        if not name:
            raise ApiError("'name' cannot be empty")
        out["name"] = name[:60]
    if "email" in data:
        out["email"] = str(data["email"])
    if "dailyTaskCapacity" in data:
        cap = data["dailyTaskCapacity"]
        if not isinstance(cap, (int, float)) or not 1 <= cap <= 30:
            raise ApiError("'dailyTaskCapacity' must be between 1 and 30")
        out["dailyTaskCapacity"] = cap
    if "onboardingComplete" in data:
        out["onboardingComplete"] = bool(data["onboardingComplete"])
    return out


@bp.post("/users/profile")
@require_auth
def create_profile():
    """Called once right after sign-up / first Google login."""
    data = _clean(body_json())
    existing = repo.get_profile(g.uid)
    if not existing:
        data.setdefault("dailyTaskCapacity", repo.DEFAULT_CAPACITY)
        data.setdefault("onboardingComplete", False)
        data["createdAt"] = now_utc()
    return jsonify(serialize(repo.save_profile(g.uid, data))), 201


@bp.get("/users/profile")
@require_auth
def get_profile():
    profile = repo.get_profile(g.uid)
    if not profile:
        raise ApiError("Profile not found", 404)
    return jsonify(serialize(profile))


@bp.patch("/users/profile")
@require_auth
def update_profile():
    return jsonify(serialize(repo.save_profile(g.uid, _clean(body_json()))))
