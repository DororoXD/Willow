"""Private digital journal (FR-05).

Entries are stored and returned to their owner only. They are NEVER analysed, scored or fed to
the burnout model (Sections 1.5 and 3.10). Writing one simply waters the tree (2 pts once a day).
"""
from flask import Blueprint, g, jsonify

from .. import repository as repo
from ..auth import require_auth
from ..errors import ApiError
from ..firebase import get_db
from ..utils import body_json, request_date, serialize

bp = Blueprint("journal", __name__)


@bp.get("/journal")
@require_auth
def list_entries():
    return jsonify([serialize(e) for e in repo.list_journal(g.uid)])


@bp.post("/journal")
@require_auth
def add_entry():
    body = body_json()
    text = str(body.get("text", "")).strip()
    if not text:
        raise ApiError("'text' is required")
    if len(text) > 10_000:
        raise ApiError("Entry is too long (max 10,000 characters)")
    day = request_date(body)
    entry = repo.add_journal(g.uid, day, text)
    return jsonify({"entry": serialize(entry), "watering": repo.water(g.uid, "journal", day)}), 201


@bp.delete("/journal/<entry_id>")
@require_auth
def delete_entry(entry_id):
    ref = get_db().collection("journalEntries").document(entry_id)
    snap = ref.get()
    if not snap.exists or snap.to_dict().get("userId") != g.uid:
        raise ApiError("Entry not found", 404)
    ref.delete()
    return "", 204
