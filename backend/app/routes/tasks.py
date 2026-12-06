"""Smart task manager (FR-01). Completing a task waters the tree (1 pt, max 3/day)."""
from flask import Blueprint, g, jsonify, request

from .. import repository as repo
from ..auth import require_auth
from ..errors import ApiError
from ..utils import body_json, now_utc, parse_date, request_date, serialize

bp = Blueprint("tasks", __name__)

PRIORITIES = {"low", "medium", "high"}
STATUSES = {"todo", "done"}


def _validate(data: dict, partial: bool) -> dict:
    out = {}
    if "title" in data or not partial:
        title = str(data.get("title", "")).strip()
        if not title:
            raise ApiError("'title' is required")
        out["title"] = title[:120]
    if "dueDate" in data or not partial:
        out["dueDate"] = parse_date(data.get("dueDate"), "dueDate")
    if "priority" in data or not partial:
        p = data.get("priority", "medium")
        if p not in PRIORITIES:
            raise ApiError("'priority' must be low, medium or high")
        out["priority"] = p
    if "size" in data or not partial:
        size = data.get("size", 1)
        if not isinstance(size, (int, float)) or not 0.5 <= size <= 5:
            raise ApiError("'size' must be between 0.5 and 5")
        out["size"] = size
    if "status" in data:
        if data["status"] not in STATUSES:
            raise ApiError("'status' must be todo or done")
        out["status"] = data["status"]
    return out


def _owned(task_id: str):
    ref, snap = repo.get_task(task_id)
    if not snap.exists or snap.to_dict().get("userId") != g.uid:
        raise ApiError("Task not found", 404)
    return ref, snap.to_dict()


@bp.get("/tasks")
@require_auth
def list_tasks():
    start = request.args.get("from")
    end = request.args.get("to")
    tasks = repo.list_tasks(
        g.uid,
        parse_date(start, "from") if start else None,
        parse_date(end, "to") if end else None,
    )
    status = request.args.get("status")
    if status:
        tasks = [t for t in tasks if t.get("status") == status]
    return jsonify([serialize(t) for t in tasks])


@bp.post("/tasks")
@require_auth
def create_task():
    data = _validate(body_json(), partial=False)
    data.update({"userId": g.uid, "status": "todo", "createdAt": now_utc(), "completedDate": None})
    return jsonify(serialize(repo.create_task(data))), 201


@bp.patch("/tasks/<task_id>")
@require_auth
def update_task(task_id):
    body = body_json()
    ref, current = _owned(task_id)
    updates = _validate(body, partial=True)
    watering = None

    if updates.get("status") == "done" and current.get("status") != "done":
        today = request_date(body)
        updates["completedDate"] = today
        updates["completedAt"] = now_utc()
        watering = repo.water(g.uid, "task", today)
    elif updates.get("status") == "todo":
        updates["completedDate"] = None
        updates["completedAt"] = None

    ref.update(updates)
    return jsonify({"task": serialize({"id": task_id, **current, **updates}), "watering": watering})


@bp.delete("/tasks/<task_id>")
@require_auth
def delete_task(task_id):
    ref, _ = _owned(task_id)
    ref.delete()
    return "", 204
