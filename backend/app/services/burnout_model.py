"""Burnout risk classification (FR-08). Loads the Scikit-learn model trained by ml/train_model.py.

Inputs: weekly CBI score + workload + sleep + productivity (never the journal, never daily mood).
If the model file is missing, a transparent rule-based fallback is used so the API still works.
"""
from pathlib import Path

import joblib
import pandas as pd

FEATURES = [
    "cbi_score",          # 0-100, weekly CBI personal burnout average
    "avg_sleep_hours",    # mean sleep hours, last 7 days
    "avg_sleep_quality",  # mean sleep quality 1-5, last 7 days
    "workload_ratio",     # mean daily load / daily capacity, last 7 days
    "tasks_completed_7d",
    "focus_sessions_7d",
]
LABELS = ["low", "moderate", "high"]

DEFAULTS = {
    "avg_sleep_hours": 7.0,
    "avg_sleep_quality": 3.0,
    "workload_ratio": 0.7,
    "tasks_completed_7d": 7,
    "focus_sessions_7d": 3,
}

_cache: dict = {}


def _load(path: str):
    if path in _cache:
        return _cache[path]
    bundle = joblib.load(path) if Path(path).exists() else None
    _cache[path] = bundle
    return bundle


def _rule_based(f: dict) -> tuple[str, dict]:
    s = (
        0.5 * f["cbi_score"] / 100
        + 0.2 * min(max((7 - f["avg_sleep_hours"]) / 3, 0), 1)
        + 0.1 * min(max((3 - f["avg_sleep_quality"]) / 2, 0), 1)
        + 0.2 * min(max(f["workload_ratio"] - 0.8, 0), 1)
    )
    # Same cut-offs used to label the synthetic training data
    label = "high" if s >= 0.45 else "moderate" if s >= 0.28 else "low"
    return label, {l: (1.0 if l == label else 0.0) for l in LABELS}


def predict(features: dict, model_path: str) -> dict:
    f = {**DEFAULTS, **{k: v for k, v in features.items() if v is not None}}
    bundle = _load(model_path)
    if bundle is None:
        label, probs = _rule_based(f)
        source = "rule-based-fallback"
    else:
        model = bundle["model"]
        X = pd.DataFrame([[f[c] for c in bundle["features"]]], columns=bundle["features"])
        label = str(model.predict(X)[0])
        probs = {str(c): round(float(p), 3) for c, p in zip(model.classes_, model.predict_proba(X)[0])}
        source = "random-forest"
    return {
        "riskClassificationCategory": label,
        "probabilities": probs,
        "features": f,
        "specificContributingVariables": contributing_factors(f),
        "modelSource": source,
    }


def contributing_factors(f: dict) -> list[dict]:
    """Human-readable reasons shown on the dashboard."""
    out = []
    if f["cbi_score"] >= 50:
        out.append({"factor": "cbi", "label": "Exhaustion symptoms", "value": f["cbi_score"],
                    "message": "Your weekly check-in shows frequent tiredness or exhaustion."})
    if f["avg_sleep_hours"] < 6.5:
        out.append({"factor": "sleep_hours", "label": "Short sleep", "value": round(f["avg_sleep_hours"], 1),
                    "message": "You've averaged under 6.5 hours of sleep this week."})
    if f["avg_sleep_quality"] <= 2.5:
        out.append({"factor": "sleep_quality", "label": "Poor sleep quality", "value": round(f["avg_sleep_quality"], 1),
                    "message": "You've rated your sleep quality as low most nights."})
    if f["workload_ratio"] > 1.0:
        out.append({"factor": "workload", "label": "Over capacity", "value": round(f["workload_ratio"], 2),
                    "message": "Your scheduled tasks exceeded your daily capacity on average."})
    return out
