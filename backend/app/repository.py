"""All Firestore reads/writes live here so routes stay short (NFR Maintainability).

Collections follow Proposal Table 3.4: users, tasks, wellnessLogs, journalEntries,
burnoutScores, gamificationState, plus focusSessions for Pomodoro productivity data (FR-12).
"""
from datetime import date

from google.cloud import firestore as gcf
from google.cloud.firestore_v1.base_query import FieldFilter

from .firebase import get_db
from .services import gamification_engine as ge
from .utils import now_utc, shift, week_start

DEFAULT_CAPACITY = 5


def _by_user(collection: str, uid: str):
    return get_db().collection(collection).where(filter=FieldFilter("userId", "==", uid))


def _docs(query) -> list[dict]:
    return [{"id": d.id, **d.to_dict()} for d in query.stream()]


# ---------- users ----------
def get_profile(uid: str) -> dict | None:
    snap = get_db().collection("users").document(uid).get()
    return {"userId": uid, **snap.to_dict()} if snap.exists else None


def save_profile(uid: str, data: dict) -> dict:
    ref = get_db().collection("users").document(uid)
    ref.set(data, merge=True)
    return {"userId": uid, **ref.get().to_dict()}


def capacity_for(uid: str) -> float:
    profile = get_profile(uid) or {}
    return float(profile.get("dailyTaskCapacity") or DEFAULT_CAPACITY)


# ---------- tasks ----------
def list_tasks(uid: str, start: str | None = None, end: str | None = None) -> list[dict]:
    q = _by_user("tasks", uid)
    if start:
        q = q.where(filter=FieldFilter("dueDate", ">=", start))
    if end:
        q = q.where(filter=FieldFilter("dueDate", "<=", end))
    if start or end:
        q = q.order_by("dueDate")
    return _docs(q)


def get_task(task_id: str) -> tuple:
    ref = get_db().collection("tasks").document(task_id)
    return ref, ref.get()


def create_task(data: dict) -> dict:
    ref = get_db().collection("tasks").document()
    ref.set(data)
    return {"id": ref.id, **data}


def tasks_completed_between(uid: str, start: str, end: str) -> int:
    q = (
        _by_user("tasks", uid)
        .where(filter=FieldFilter("completedDate", ">=", start))
        .where(filter=FieldFilter("completedDate", "<=", end))
    )
    return len(list(q.stream()))


# ---------- wellness logs (daily mood + sleep share one doc per day) ----------
def upsert_wellness(uid: str, day: str, fields: dict) -> dict:
    ref = get_db().collection("wellnessLogs").document(f"{uid}_{day}")
    ref.set({"userId": uid, "date": day, "updatedAt": now_utc(), **fields}, merge=True)
    return {"logId": ref.id, **ref.get().to_dict()}


def get_wellness(uid: str, day: str) -> dict | None:
    snap = get_db().collection("wellnessLogs").document(f"{uid}_{day}").get()
    return {"logId": snap.id, **snap.to_dict()} if snap.exists else None


def wellness_between(uid: str, start: str, end: str) -> list[dict]:
    q = (
        _by_user("wellnessLogs", uid)
        .where(filter=FieldFilter("date", ">=", start))
        .where(filter=FieldFilter("date", "<=", end))
        .order_by("date")
    )
    return _docs(q)


# ---------- journal (stored only; never read or analysed by the system) ----------
def add_journal(uid: str, day: str, text: str) -> dict:
    data = {"userId": uid, "date": day, "text": text, "createdAt": now_utc()}
    ref = get_db().collection("journalEntries").document()
    ref.set(data)
    return {"id": ref.id, **data}


def list_journal(uid: str, limit: int = 50) -> list[dict]:
    q = _by_user("journalEntries", uid).order_by("createdAt", direction=gcf.Query.DESCENDING).limit(limit)
    return _docs(q)


def journal_count_between(uid: str, start: str, end: str) -> int:
    q = (
        _by_user("journalEntries", uid)
        .where(filter=FieldFilter("date", ">=", start))
        .where(filter=FieldFilter("date", "<=", end))
    )
    return len(list(q.stream()))


# ---------- focus sessions ----------
def add_focus_session(data: dict) -> dict:
    ref = get_db().collection("focusSessions").document()
    ref.set(data)
    return {"id": ref.id, **data}


def focus_between(uid: str, start: str, end: str) -> list[dict]:
    q = (
        _by_user("focusSessions", uid)
        .where(filter=FieldFilter("date", ">=", start))
        .where(filter=FieldFilter("date", "<=", end))
    )
    return _docs(q)


# ---------- burnout scores ----------
def add_burnout_score(data: dict) -> dict:
    ref = get_db().collection("burnoutScores").document()
    ref.set(data)
    return {"scoreId": ref.id, **data}


def latest_burnout(uid: str) -> dict | None:
    q = _by_user("burnoutScores", uid).order_by("entryTimestamp", direction=gcf.Query.DESCENDING).limit(1)
    docs = _docs(q)
    return docs[0] if docs else None


# ---------- gamification state (doc id = uid) ----------
def update_gamification(uid: str, fn):
    """Read-modify-write the user's tree state inside a transaction.
    `fn(state) -> (state, result)`; returns (state, result)."""
    db = get_db()
    ref = db.collection("gamificationState").document(uid)

    @gcf.transactional
    def _run(txn):
        snap = ref.get(transaction=txn)
        state = snap.to_dict() if snap.exists else ge.default_state()
        state, result = fn(state)
        txn.set(ref, {**state, "userId": uid})
        return state, result

    return _run(db.transaction())


def water(uid: str, action: str, day: str) -> dict:
    _, result = update_gamification(uid, lambda s: ge.record_action(s, action, day))
    return result


# ---------- aggregates ----------
def weekly_stats(uid: str, today: str, state: dict) -> dict:
    start = week_start(today)
    logs = wellness_between(uid, start, today)
    return {
        "moodDays": sum(1 for l in logs if l.get("dailyMoodScore") is not None),
        "sleepDays": sum(1 for l in logs if l.get("sleepHours") is not None),
        "goodSleepNights": sum(1 for l in logs if (l.get("sleepHours") or 0) >= 7),
        "journalEntries": journal_count_between(uid, start, today),
        "tasksCompleted": tasks_completed_between(uid, start, today),
        "focusSessions": len(focus_between(uid, start, today)),
        "wateredDays": sum(1 for d in state.get("wateredDates", []) if start <= d <= today),
    }


def burnout_features(uid: str, today: str, cbi_score: float) -> dict:
    """Builds the classifier input from the last 7 days (Section 3.8)."""
    start = shift(today, -6)
    logs = wellness_between(uid, start, today)
    sleep = [l["sleepHours"] for l in logs if l.get("sleepHours") is not None]
    quality = [l["sleepQuality"] for l in logs if l.get("sleepQuality") is not None]

    capacity = capacity_for(uid)
    tasks = list_tasks(uid, start, today)
    total_load = sum(t.get("size") or 1 for t in tasks)

    return {
        "cbi_score": cbi_score,
        "avg_sleep_hours": sum(sleep) / len(sleep) if sleep else None,
        "avg_sleep_quality": sum(quality) / len(quality) if quality else None,
        "workload_ratio": (total_load / 7) / capacity if tasks else None,
        "tasks_completed_7d": tasks_completed_between(uid, start, today),
        "focus_sessions_7d": len(focus_between(uid, start, today)),
    }


def iso_week(day: str) -> int:
    return date.fromisoformat(day).isocalendar()[1]
