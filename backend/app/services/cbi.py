"""Copenhagen Burnout Inventory - personal burnout subscale (FR-15, Section 3.8, Table 3.5).

Standard CBI scoring: each answer maps to 0/25/50/75/100 and the subscale score is the mean.
Commonly used cut-offs: < 50 low, 50-74 moderate, >= 75 high.
Results are indicative self-awareness information, not a clinical score (Section 3.10).
"""

QUESTIONS = [
    "How often do you feel tired?",
    "How often are you physically exhausted?",
    "How often are you emotionally exhausted?",
    "How often do you think, “I can't take it anymore”?",
    "How often do you feel worn out?",
    "How often do you feel weak and susceptible to illness?",
]

# Answer index sent by the app -> CBI points
SCALE = [
    {"label": "Never / almost never", "value": 0},
    {"label": "Seldom", "value": 25},
    {"label": "Sometimes", "value": 50},
    {"label": "Often", "value": 75},
    {"label": "Always", "value": 100},
]


def score(answers: list[int]) -> float:
    if not isinstance(answers, list) or len(answers) != len(QUESTIONS):
        raise ValueError(f"Expected {len(QUESTIONS)} answers")
    if any(not isinstance(a, int) or not 0 <= a < len(SCALE) for a in answers):
        raise ValueError(f"Each answer must be an integer 0-{len(SCALE) - 1}")
    return round(sum(SCALE[a]["value"] for a in answers) / len(answers), 1)


def band(cbi_score: float) -> str:
    if cbi_score >= 75:
        return "high"
    if cbi_score >= 50:
        return "moderate"
    return "low"
