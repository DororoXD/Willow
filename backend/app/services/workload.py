"""Rule-based daily workload capacity score (FR-02, FR-13). No machine learning."""

GREEN, AMBER, RED = "green", "amber", "red"
AMBER_RATIO = 0.75  # at 75% of capacity the day turns amber


def day_load(tasks: list[dict]) -> float:
    """Sum of task sizes (default weight 1) scheduled for one day."""
    return float(sum(t.get("size") or 1 for t in tasks))


def flag_for(load: float, capacity: float) -> str:
    capacity = capacity if capacity and capacity > 0 else 1
    ratio = load / capacity
    if ratio > 1:
        return RED
    if ratio >= AMBER_RATIO:
        return AMBER
    return GREEN


def workload_by_day(tasks: list[dict], days: list[str], capacity: float) -> dict:
    by_day = {d: [] for d in days}
    for t in tasks:
        if t.get("dueDate") in by_day:
            by_day[t["dueDate"]].append(t)
    out = {}
    for d, items in by_day.items():
        load = day_load(items)
        out[d] = {
            "load": load,
            "capacity": capacity,
            "taskCount": len(items),
            "flag": flag_for(load, capacity),
        }
    return out
