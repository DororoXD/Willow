from datetime import date

import numpy as np

PRIORITY_RANK = {"high": 2, "medium": 1, "low": 0}
RISK_RANK = {"low": 0, "moderate": 1, "high": 2}
GOOD_SLEEP = 7.0
MIN_STRAIN_DAYS = 4


def _day_name(day: str) -> str:
    return date.fromisoformat(day).strftime("%A")


def _short_day(day: str) -> str:
    return date.fromisoformat(day).strftime("%a")


def _mean(values: list) -> float | None:
    values = [v for v in values if v is not None]
    return sum(values) / len(values) if values else None


def _fmt(v: float) -> str:
    return f"{v:.0f}" if float(v).is_integer() else f"{v:.1f}"


def _size(task: dict) -> float:
    return float(task.get("size") or 1)


def personal_tips(today: str, days_ahead: list[str], logs: list[dict], tasks: list[dict],
                  capacity: float, focus_count: int, limit: int = 4) -> list[dict]:
    tips = []
    open_tasks = [t for t in tasks if t.get("status") != "done"]

    loads = {d: 0.0 for d in days_ahead}
    for t in open_tasks:
        if t.get("dueDate") in loads:
            loads[t["dueDate"]] += _size(t)
    overloaded = [d for d in days_ahead if loads[d] > capacity]
    if overloaded:
        busy = overloaded[0]
        movable = sorted(
            (t for t in open_tasks if t.get("dueDate") == busy),
            key=lambda t: (PRIORITY_RANK.get(t.get("priority"), 1), _size(t)),
        )
        lighter = sorted(
            (d for d in days_ahead if d != busy and loads[d] + _size(movable[0]) <= capacity),
            key=lambda d: (loads[d], d),
        )
        message = f"{_day_name(busy)} has {_fmt(loads[busy])} of {_fmt(capacity)} capacity planned."
        if lighter:
            message += (f" Moving '{movable[0]['title']}' to {_day_name(lighter[0])} "
                        f"({_fmt(loads[lighter[0]])} planned) would even it out.")
        else:
            message += f" Could '{movable[0]['title']}' wait until next week?"
        tips.append({"kind": "workload", "icon": "calendar", "title": "Spread out a busy day", "message": message})

    overdue = sorted(
        (t for t in open_tasks if (t.get("dueDate") or today) < today),
        key=lambda t: (-PRIORITY_RANK.get(t.get("priority"), 1), t.get("dueDate")),
    )
    if overdue:
        count = len(overdue)
        tips.append({
            "kind": "overdue", "icon": "task",
            "title": "Clear one overdue task",
            "message": f"You have {count} overdue task{'s' if count > 1 else ''}. "
                       f"Start with '{overdue[0]['title']}' and close it before adding anything new.",
        })

    sleep = [(l["date"], l["sleepHours"]) for l in logs if l.get("sleepHours") is not None]
    avg_sleep = _mean([h for _, h in sleep])
    if len(sleep) >= 2 and avg_sleep < GOOD_SLEEP:
        best_day, best = max(sleep, key=lambda x: x[1])
        target = min(GOOD_SLEEP, avg_sleep + 0.5)
        message = f"You averaged {avg_sleep:.1f} h over {len(sleep)} logged nights."
        if best >= avg_sleep + 0.5:
            message += f" Your best was {_day_name(best_day)} ({best:.1f} h), so repeat that evening routine."
        message += f" Aim for {target:.1f} h for the next three nights."
        tips.append({"kind": "sleep", "icon": "sleep", "title": "Win back some sleep", "message": message})

    quality = _mean([l.get("sleepQuality") for l in logs])
    if quality is not None and quality <= 2.5:
        tips.append({
            "kind": "sleep_quality", "icon": "sleep",
            "title": "Make sleep more restful",
            "message": f"You rated your sleep {quality:.1f} out of 5 on average. Put your phone away "
                       "30 minutes before bed and keep the room dark and cool.",
        })

    upcoming_high = sorted(
        (t for t in open_tasks if t.get("priority") == "high" and (t.get("dueDate") or "") >= today),
        key=lambda t: t["dueDate"],
    )
    if focus_count < 3 and upcoming_high:
        t = upcoming_high[0]
        when = "today" if t["dueDate"] == today else _day_name(t["dueDate"])
        tips.append({
            "kind": "focus", "icon": "focus",
            "title": "Protect focus time",
            "message": f"You've done {focus_count} focus session{'s' if focus_count != 1 else ''} this week. "
                       f"Try two on '{t['title']}' before it's due {when}.",
        })

    moods = [l.get("dailyMoodScore") for l in sorted(logs, key=lambda l: l["date"])
             if l.get("dailyMoodScore") is not None]
    if len(moods) >= 3 and _mean(moods[-3:]) <= 2.5:
        tips.append({
            "kind": "mood", "icon": "mood",
            "title": "Be gentle with yourself",
            "message": "Your mood has been low for the last few check-ins. Plan one small thing you enjoy today, "
                       "or talk to someone you trust.",
        })

    if not tips:
        tips.append({
            "kind": "steady", "icon": "leaf",
            "title": "Keep your rhythm",
            "message": "Your sleep and workload look steady. Keep checking in so Willow can spot changes early.",
        })
    return tips[:limit]


def _stat(key, label, unit, now, before, higher_is_better=True, digits=0):
    change = None if now is None or before is None else round(now - before, digits or 1)
    better = None
    if change:
        better = change > 0 if higher_is_better else change < 0
    return {
        "key": key, "label": label, "unit": unit,
        "value": None if now is None else round(now, digits),
        "previous": None if before is None else round(before, digits),
        "change": change, "better": better,
    }


def weekly_summary(start: str, end: str, this_week: dict, last_week: dict, busiest: tuple | None) -> dict:
    stats = [
        _stat("sleep", "Avg sleep", "h", this_week["avgSleep"], last_week["avgSleep"], digits=1),
        _stat("mood", "Avg mood", "/5", this_week["avgMood"], last_week["avgMood"], digits=1),
        _stat("tasks", "Tasks done", "", this_week["tasksCompleted"], last_week["tasksCompleted"]),
        _stat("focus", "Focus", "", this_week["focusSessions"], last_week["focusSessions"]),
        _stat("journal", "Journal", "", this_week["journalEntries"], last_week["journalEntries"]),
        _stat("watered", "Watered days", "/7", this_week["wateredDays"], last_week["wateredDays"]),
    ]

    phrases = {
        "sleep": lambda c: f"slept {abs(c):.1f} h {'more' if c > 0 else 'less'} a night",
        "mood": lambda c: f"your mood was {abs(c):.1f} points {'higher' if c > 0 else 'lower'}",
        "tasks": lambda c: f"finished {abs(c):.0f} {'more' if c > 0 else 'fewer'} tasks",
        "focus": lambda c: f"did {abs(c):.0f} {'more' if c > 0 else 'fewer'} focus sessions",
        "journal": lambda c: f"journaled {abs(c):.0f} {'more' if c > 0 else 'fewer'} times",
        "watered": lambda c: f"watered your willow on {abs(c):.0f} {'more' if c > 0 else 'fewer'} days",
    }
    scale = {"sleep": 1.0, "mood": 1.0, "tasks": 3.0, "focus": 2.0, "journal": 2.0, "watered": 2.0}
    ranked = sorted((s for s in stats if s["change"]), key=lambda s: -abs(s["change"]) / scale[s["key"]])
    highlights = [phrases[s["key"]](s["change"]) for s in ranked if s["better"]][:2]
    watch = [phrases[s["key"]](s["change"]) for s in ranked if s["better"] is False][:2]

    has_history = any(s["previous"] for s in stats)
    if not has_history:
        headline = "Your first week with Willow. Next week you'll see how it compares."
    elif highlights and not watch:
        headline = "A better week. Compared with last week, you " + " and ".join(highlights) + "."
    elif watch and not highlights:
        headline = "A tougher week. Compared with last week, you " + " and ".join(watch) + "."
    elif highlights:
        headline = f"A mixed week. You {highlights[0]}, but {watch[0]}."
    else:
        headline = "A steady week, much like the last one."

    notes = []
    if busiest:
        day, load, capacity = busiest
        notes.append(f"Busiest day: {_day_name(day)} ({_fmt(load)} of {_fmt(capacity)} capacity).")
    if this_week["avgSleep"] is not None:
        notes.append(f"You logged sleep on {this_week['sleepDays']} of 7 nights.")

    return {"from": start, "to": end, "headline": headline, "stats": stats,
            "highlights": highlights, "watchFor": watch, "notes": notes}


def daily_strain(sleep: float | None, quality: float | None, mood: float | None, load_ratio: float | None):
    parts = []
    if sleep is not None:
        parts.append((0.30, min(max((GOOD_SLEEP - sleep) / 3, 0), 1)))
    if quality is not None:
        parts.append((0.15, min(max((3 - quality) / 2, 0), 1)))
    if mood is not None:
        parts.append((0.25, min(max((3 - mood) / 2, 0), 1)))
    if load_ratio is not None:
        parts.append((0.30, min(max(load_ratio - 0.8, 0), 1)))
    if not parts:
        return None
    total = sum(w for w, _ in parts)
    return round(sum(w * v for w, v in parts) / total, 3)


def strain_series(days: list[str], logs: list[dict], load_ratios: dict) -> list[dict]:
    by_day = {l["date"]: l for l in logs}
    out = []
    for d in days:
        log = by_day.get(d, {})
        has_log = any(log.get(k) is not None for k in ("sleepHours", "sleepQuality", "dailyMoodScore"))
        out.append({
            "date": d,
            "strain": daily_strain(
                log.get("sleepHours"), log.get("sleepQuality"), log.get("dailyMoodScore"),
                load_ratios.get(d) if has_log or load_ratios.get(d) else None,
            ),
        })
    return out


def early_warning(series: list[dict], logs: list[dict], last_risk: str | None,
                  projected_risk: str | None) -> dict:
    points = [(i, p["strain"]) for i, p in enumerate(series) if p["strain"] is not None]
    result = {"level": "none", "title": "", "message": "", "signals": [],
              "projectedRisk": projected_risk, "series": series}
    if len(points) < MIN_STRAIN_DAYS:
        result["message"] = "Keep logging mood and sleep for a few days so Willow can spot trends."
        return result

    recent = [v for i, v in points if i >= len(series) - 3]
    earlier = [v for i, v in points if i < len(series) - 7]
    recent_avg = _mean(recent) or 0
    baseline = _mean(earlier)
    last7 = [(i, v) for i, v in points if i >= len(series) - 7]
    slope = None
    if len(last7) >= MIN_STRAIN_DAYS:
        xs, ys = zip(*last7)
        slope = float(np.polyfit(xs, ys, 1)[0])

    signals = []
    half = len(series) // 2
    first = {l["date"]: l for l in logs if l["date"] < series[half]["date"]}
    second = {l["date"]: l for l in logs if l["date"] >= series[half]["date"]}
    s1 = _mean([l.get("sleepHours") for l in first.values()])
    s2 = _mean([l.get("sleepHours") for l in second.values()])
    if s1 is not None and s2 is not None and s2 <= s1 - 0.5:
        signals.append(f"Sleep is down {s1 - s2:.1f} h a night compared with the week before.")
    m1 = _mean([l.get("dailyMoodScore") for l in first.values()])
    m2 = _mean([l.get("dailyMoodScore") for l in second.values()])
    if m1 is not None and m2 is not None and m2 <= m1 - 0.5:
        signals.append(f"Mood has dropped from {m1:.1f} to {m2:.1f} out of 5.")
    if slope is not None and slope > 0.02:
        signals.append("Your daily strain has risen on most days this week.")

    risk_up = (projected_risk is not None and last_risk is not None
               and RISK_RANK.get(projected_risk, 0) > RISK_RANK.get(last_risk, 0))
    rising = slope is not None and slope > 0.03 and recent_avg >= 0.45
    drifting = (slope is not None and slope > 0.02 and baseline is not None
                and recent_avg >= baseline + 0.1) or recent_avg >= 0.4

    if risk_up or rising:
        result.update(
            level="warning",
            title="Heads up: you may be heading toward burnout",
            message=(f"Based on this week so far, your risk looks closer to {projected_risk}. "
                     if risk_up else "Your sleep, mood and workload have been getting harder this week. ")
            + "Take the weekly check-in and pick one suggestion to try today.",
        )
    elif drifting and signals:
        result.update(
            level="watch",
            title="Something to keep an eye on",
            message="A few signs are drifting the wrong way. Small changes now are easier than catching up later.",
        )
    result["signals"] = signals
    result["strainNow"] = round(recent_avg, 2)
    result["strainSlope"] = None if slope is None else round(slope, 3)
    return result