"""Train the baseline burnout classifier (Sprint 5) and report accuracy/precision/recall/F1 (Section 3.9).

Usage:
    python ml/generate_synthetic_data.py
    python ml/train_model.py                       # uses ml/data/synthetic_burnout.csv
    python ml/train_model.py --data my_data.csv    # any CSV with the same columns

Output:
    ml/models/burnout_model.joblib   (loaded by app/services/burnout_model.py)
    ml/models/metrics.json           (paste these numbers into your report)
"""
import argparse
import json
from pathlib import Path

import joblib
import pandas as pd
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix
from sklearn.model_selection import cross_val_score, train_test_split

HERE = Path(__file__).parent
FEATURES = [
    "cbi_score", "avg_sleep_hours", "avg_sleep_quality",
    "workload_ratio", "tasks_completed_7d", "focus_sessions_7d",
]
LABELS = ["low", "moderate", "high"]


def main(data_path: Path):
    df = pd.read_csv(data_path)
    X, y = df[FEATURES], df["risk_level"]
    X_train, X_val, y_train, y_val = train_test_split(
        X, y, test_size=0.2, stratify=y, random_state=42
    )

    model = RandomForestClassifier(
        n_estimators=200, max_depth=8, min_samples_leaf=5,
        class_weight="balanced", random_state=42,
    )
    model.fit(X_train, y_train)
    pred = model.predict(X_val)

    report = classification_report(y_val, pred, labels=LABELS, output_dict=True, zero_division=0)
    cv = cross_val_score(model, X, y, cv=5, scoring="f1_macro")
    print(classification_report(y_val, pred, labels=LABELS, zero_division=0))
    print("Confusion matrix (rows = true, cols = predicted):", LABELS)
    print(confusion_matrix(y_val, pred, labels=LABELS))
    print(f"5-fold CV macro F1: {cv.mean():.3f} +/- {cv.std():.3f}")

    importances = dict(sorted(
        zip(FEATURES, model.feature_importances_.round(3).tolist()), key=lambda kv: -kv[1]
    ))
    print("Feature importance:", importances)

    out_dir = HERE / "models"
    out_dir.mkdir(exist_ok=True)
    joblib.dump({"model": model, "features": FEATURES, "labels": LABELS}, out_dir / "burnout_model.joblib")
    (out_dir / "metrics.json").write_text(json.dumps({
        "accuracy": round(accuracy_score(y_val, pred), 4),
        "macro_f1_cv_mean": round(float(cv.mean()), 4),
        "per_class": {l: {k: round(v, 4) for k, v in report[l].items()} for l in LABELS},
        "feature_importance": importances,
        "train_rows": len(X_train),
        "validation_rows": len(X_val),
    }, indent=2))
    print(f"Saved model to {out_dir / 'burnout_model.joblib'}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", type=Path, default=HERE / "data" / "synthetic_burnout.csv")
    main(ap.parse_args().data)
