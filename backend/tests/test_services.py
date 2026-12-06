"""Unit tests for CBI scoring (TC-02), workload flags (TC-10), trends (TC-11) and the model (TC-06)."""
import pytest

from app.services import burnout_model, cbi
from app.services.trends import detect_trends
from app.services.workload import flag_for, workload_by_day
from app.utils import date_range


def test_cbi_scoring_tc02():
    assert cbi.score([0] * 6) == 0
    assert cbi.score([4] * 6) == 100
    assert cbi.score([2, 2, 3, 3, 1, 1]) == 50.0
    assert cbi.band(50) == "moderate" and cbi.band(80) == "high" and cbi.band(10) == "low"


def test_cbi_rejects_bad_answers():
    with pytest.raises(ValueError):
        cbi.score([1, 2, 3])
    with pytest.raises(ValueError):
        cbi.score([5] * 6)


def test_workload_flags_tc10():
    assert flag_for(2, 5) == "green"
    assert flag_for(4, 5) == "amber"
    assert flag_for(6, 5) == "red"
    tasks = [{"dueDate": "2026-11-02", "size": 1}] * 4
    result = workload_by_day(tasks, ["2026-11-02", "2026-11-03"], capacity=3)
    assert result["2026-11-02"]["flag"] == "red"
    assert result["2026-11-03"]["flag"] == "green"


def test_trend_detects_sleep_decline_tc11():
    days = date_range("2026-11-01", "2026-11-07")
    logs = [{"date": d, "sleepHours": 8 - i * 0.5, "dailyMoodScore": 3} for i, d in enumerate(days)]
    out = detect_trends(logs, {}, days)
    assert any(i["metric"] == "sleep" and i["direction"] == "down" for i in out["insights"])
    assert len(out["series"]) == 7


def test_trend_needs_enough_points():
    days = date_range("2026-11-01", "2026-11-07")
    out = detect_trends([{"date": days[0], "sleepHours": 7}], {}, days)
    assert out["insights"] == []


def test_high_risk_pattern_tc06(tmp_path):
    # Works with the trained model if present, otherwise the rule-based fallback.
    from app.config import Config
    result = burnout_model.predict(
        {"cbi_score": 85, "avg_sleep_hours": 5, "avg_sleep_quality": 1.5,
         "workload_ratio": 1.5, "tasks_completed_7d": 4, "focus_sessions_7d": 1},
        Config.MODEL_PATH,
    )
    assert result["riskClassificationCategory"] in ("moderate", "high")
    assert result["specificContributingVariables"]


def test_low_risk_pattern():
    from app.config import Config
    result = burnout_model.predict(
        {"cbi_score": 10, "avg_sleep_hours": 8, "avg_sleep_quality": 4.5,
         "workload_ratio": 0.5, "tasks_completed_7d": 14, "focus_sessions_7d": 8},
        Config.MODEL_PATH,
    )
    assert result["riskClassificationCategory"] == "low"
