import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent


class Config:
    DEV_AUTH_BYPASS = os.getenv("DEV_AUTH_BYPASS", "0") == "1"
    MODEL_PATH = os.getenv(
        "MODEL_PATH", str(BASE_DIR / "ml" / "models" / "burnout_model.joblib")
    )
    JSON_SORT_KEYS = False


class TestConfig(Config):
    TESTING = True
    DEV_AUTH_BYPASS = True
