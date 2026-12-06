"""Personalised wellness recommendations (FR-09) based on risk level and contributing factors."""

BASE = {
    "low": [
        "You're doing well. Keep your routine of check-ins, sleep and breaks going.",
        "Plan tomorrow's top 3 tasks tonight so mornings feel lighter.",
    ],
    "moderate": [
        "Schedule at least one proper break block each day this week.",
        "Try two Pomodoro sessions on your hardest task, then stop for the day.",
        "Move one non-urgent task to next week to give yourself breathing room.",
    ],
    "high": [
        "Your recent check-ins suggest you're running low. Please consider talking to someone you trust.",
        "Your campus counselling service or a support line can help. See Support Resources.",
        "Cut today's plan down to what is truly due and rest as soon as it's done.",
    ],
}

FACTOR_TIPS = {
    "sleep_hours": "Aim to be in bed 30 minutes earlier for the next three nights.",
    "sleep_quality": "Put your phone away 30 minutes before bed and keep the room dark and cool.",
    "workload": "Lower the number of tasks due on your red days in the calendar, or raise your capacity only if it feels realistic.",
    "cbi": "Notice when you feel most drained this week and protect a short recovery break right after it.",
}


def recommend(risk_level: str, factors: list[dict]) -> dict:
    tips = list(BASE.get(risk_level, BASE["low"]))
    for f in factors:
        tip = FACTOR_TIPS.get(f["factor"])
        if tip and tip not in tips:
            tips.append(tip)
    return {
        "riskLevel": risk_level,
        "tips": tips,
        "showSupportResources": risk_level == "high",
        "disclaimer": "Willow is a self-awareness tool and does not provide a clinical diagnosis.",
    }
