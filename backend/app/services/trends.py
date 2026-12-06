"""Lightweight trend detection with Pandas and NumPy (FR-14, Section 3.8).

Computes a 3-day rolling average and a linear trend line (np.polyfit) for mood, sleep
and workload over the recent window, then turns notable slopes into plain-language insights.
"""
import numpy as np
import pandas as pd

MIN_POINTS = 4
# Slope thresholds per day
SLEEP_SLOPE = 0.1  # hours/day
MOOD_SLOPE = 0.1  # mood points/day
LOAD_SLOPE = 0.2  # task weight/day


def _slope(series: pd.Series) -> float | None:
    s = series.dropna()
    if len(s) < MIN_POINTS:
        return None
    x = np.array([(d - s.index[0]).days for d in s.index], dtype=float)
    return float(np.polyfit(x, s.to_numpy(dtype=float), 1)[0])


def detect_trends(logs: list[dict], load_by_day: dict, days: list[str]) -> dict:
    idx = pd.to_datetime(days)
    df = pd.DataFrame(index=idx, columns=["mood", "sleep", "load"], dtype=float)
    for log in logs:
        ts = pd.Timestamp(log["date"])
        if ts in df.index:
            df.loc[ts, "mood"] = log.get("dailyMoodScore")
            df.loc[ts, "sleep"] = log.get("sleepHours")
    for d, info in load_by_day.items():
        ts = pd.Timestamp(d)
        if ts in df.index:
            df.loc[ts, "load"] = info["load"]

    df = df.astype(float)
    rolling = df.rolling(3, min_periods=1).mean()

    series = []
    for ts in df.index:
        row = df.loc[ts]
        series.append(
            {
                "date": ts.date().isoformat(),
                "mood": None if pd.isna(row["mood"]) else row["mood"],
                "sleep": None if pd.isna(row["sleep"]) else row["sleep"],
                "load": None if pd.isna(row["load"]) else row["load"],
                "moodAvg3": None if pd.isna(rolling.loc[ts, "mood"]) else round(rolling.loc[ts, "mood"], 2),
                "sleepAvg3": None if pd.isna(rolling.loc[ts, "sleep"]) else round(rolling.loc[ts, "sleep"], 2),
            }
        )

    n = len(days)
    insights = []
    sleep_slope = _slope(df["sleep"])
    if sleep_slope is not None:
        change = sleep_slope * (n - 1)
        if sleep_slope <= -SLEEP_SLOPE:
            insights.append({
                "metric": "sleep", "direction": "down", "severity": "warning",
                "message": f"Your sleep has dropped by about {abs(change):.1f} h over the last {n} days.",
            })
        elif sleep_slope >= SLEEP_SLOPE:
            insights.append({
                "metric": "sleep", "direction": "up", "severity": "positive",
                "message": f"Nice! You're sleeping about {change:.1f} h more than {n} days ago.",
            })

    mood_slope = _slope(df["mood"])
    if mood_slope is not None:
        if mood_slope <= -MOOD_SLOPE:
            insights.append({
                "metric": "mood", "direction": "down", "severity": "warning",
                "message": "Your daily mood has been trending down lately. Be gentle with yourself.",
            })
        elif mood_slope >= MOOD_SLOPE:
            insights.append({
                "metric": "mood", "direction": "up", "severity": "positive",
                "message": "Your mood has been improving over the past days.",
            })

    load_slope = _slope(df["load"])
    if load_slope is not None and load_slope >= LOAD_SLOPE:
        insights.append({
            "metric": "workload", "direction": "up", "severity": "warning",
            "message": "Your scheduled workload keeps climbing. Consider spreading tasks out.",
        })

    return {
        "series": series,
        "slopes": {"sleep": sleep_slope, "mood": mood_slope, "load": load_slope},
        "insights": insights,
    }
