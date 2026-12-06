from datetime import date, datetime, timedelta, timezone

from flask import request

from .errors import ApiError


def parse_date(value: str, field: str = "date") -> str:
    try:
        return date.fromisoformat(value).isoformat()
    except (TypeError, ValueError):
        raise ApiError(f"'{field}' must be YYYY-MM-DD", 400)


def request_date(body: dict | None = None) -> str:
    """The app sends the user's *local* date so a 1am check-in counts for the right day."""
    raw = (body or {}).get("date") or request.args.get("date")
    return parse_date(raw) if raw else date.today().isoformat()


def shift(day: str, days: int) -> str:
    return (date.fromisoformat(day) + timedelta(days=days)).isoformat()


def date_range(start: str, end: str) -> list[str]:
    d, last = date.fromisoformat(start), date.fromisoformat(end)
    out = []
    while d <= last:
        out.append(d.isoformat())
        d += timedelta(days=1)
    return out


def week_start(day: str) -> str:
    d = date.fromisoformat(day)
    return (d - timedelta(days=d.weekday())).isoformat()  # Monday


def now_utc() -> datetime:
    return datetime.now(timezone.utc)


def body_json() -> dict:
    data = request.get_json(silent=True)
    if data is None:
        return {}
    if not isinstance(data, dict):
        raise ApiError("Body must be a JSON object", 400)
    return data


def require_int(data: dict, field: str, lo: int, hi: int) -> int:
    value = data.get(field)
    if not isinstance(value, (int, float)) or not lo <= value <= hi:
        raise ApiError(f"'{field}' must be a number from {lo} to {hi}", 400)
    return int(value)


def require_float(data: dict, field: str, lo: float, hi: float) -> float:
    value = data.get(field)
    if not isinstance(value, (int, float)) or not lo <= value <= hi:
        raise ApiError(f"'{field}' must be a number from {lo} to {hi}", 400)
    return float(value)


def serialize(doc: dict) -> dict:
    """Convert Firestore timestamps to ISO strings so they can be sent as JSON."""
    out = {}
    for k, v in doc.items():
        out[k] = v.isoformat() if isinstance(v, datetime) else v
    return out
