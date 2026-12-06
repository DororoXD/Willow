"""Generate a synthetic burnout dataset (Section 3.8).

Real burnout-labelled data isn't available yet, so this builds records whose relationships follow
the literature in Chapter 2: higher CBI exhaustion, shorter/poorer sleep and workload above capacity
all push risk up (e.g. Liu et al., 2023 on workload; Wilton et al., 2024 on sleep).

Usage:  python ml/generate_synthetic_data.py --rows 3000
Output: ml/data/synthetic_burnout.csv
"""
import argparse
from pathlib import Path

import numpy as np
import pandas as pd

OUT = Path(__file__).parent / "data" / "synthetic_burnout.csv"


def generate(rows: int, seed: int = 42) -> pd.DataFrame:
    rng = np.random.default_rng(seed)
    z = rng.normal(0, 1, rows)  # hidden "strain" level for each simulated person-week

    cbi = np.clip(45 + 20 * z + rng.normal(0, 10, rows), 0, 100)
    sleep_h = np.clip(7.0 - 0.7 * z + rng.normal(0, 0.8, rows), 3.5, 10)
    sleep_q = np.clip(np.round(3.2 - 0.6 * z + 0.3 * (sleep_h - 7) + rng.normal(0, 0.7, rows)), 1, 5)
    workload = np.clip(0.8 + 0.25 * z + rng.normal(0, 0.2, rows), 0.1, 2.5)
    tasks_done = rng.poisson(np.clip(12 - 2.5 * z, 1, None))
    focus = rng.poisson(np.clip(6 - 1.5 * z, 0.2, None))

    risk = (
        0.50 * cbi / 100
        + 0.20 * np.clip((7 - sleep_h) / 3, 0, 1)
        + 0.10 * np.clip((3 - sleep_q) / 2, 0, 1)
        + 0.20 * np.clip(workload - 0.8, 0, 1)
        + rng.normal(0, 0.03, rows)
    )
    label = np.where(risk >= 0.45, "high", np.where(risk >= 0.28, "moderate", "low"))

    return pd.DataFrame({
        "cbi_score": cbi.round(1),
        "avg_sleep_hours": sleep_h.round(2),
        "avg_sleep_quality": sleep_q,
        "workload_ratio": workload.round(3),
        "tasks_completed_7d": tasks_done,
        "focus_sessions_7d": focus,
        "risk_level": label,
    })


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--rows", type=int, default=3000)
    ap.add_argument("--seed", type=int, default=42)
    args = ap.parse_args()

    df = generate(args.rows, args.seed)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(OUT, index=False)
    print(f"Wrote {len(df)} rows to {OUT}")
    print(df["risk_level"].value_counts())
