# Willow 🌿

A burnout-prevention app for university students and working professionals that combines workload and wellness tracking, with a virtual willow tree you grow by looking after yourself.

* **Mobile app:** Flutter (Dart), Android + iOS
* **API:** Python Flask REST API
* **Database / login:** Firebase Firestore + Firebase Authentication
* **ML:** Scikit-learn Random Forest burnout classifier (Pandas + NumPy)

Open the **`willow/` folder** in VS Code (File → Open Folder). Both the app and the API live in it.

---

## 1. Folder structure

```
willow/
├── README.md
├── .gitignore
├── .vscode/
│   ├── launch.json                 Run/debug buttons: "Willow API", "Willow App", "Run API + App"
│   ├── settings.json
│   └── extensions.json             Recommended VS Code extensions (Flutter, Dart, Python)
│
├── firebase/
│   ├── firebase.json
│   ├── firestore.rules             Owner-only security rules (NFR Security)
│   └── firestore.indexes.json      Composite indexes the API queries need
│
├── backend/                        ── Python Flask API ──
│   ├── run.py                      Start the server:  python run.py
│   ├── requirements.txt
│   ├── .env.example                Copy to .env
│   ├── app/
│   │   ├── __init__.py             create_app(): registers all routes + error handlers
│   │   ├── config.py
│   │   ├── errors.py               ApiError → clean JSON errors
│   │   ├── firebase.py             Firebase Admin SDK + Firestore client
│   │   ├── auth.py                 @require_auth: verifies Firebase ID token (FR-11)
│   │   ├── utils.py                Dates, validation, JSON helpers
│   │   ├── repository.py           ALL Firestore reads/writes (Table 3.4 collections)
│   │   ├── services/               Business logic (pure Python, unit-tested)
│   │   │   ├── gamification_engine.py  Tree watering 2/2/2/1×3, 6-pt threshold, stages, streaks,
│   │   │   │                           leaf thinning, badges, weekly challenges (FR-06, FR-07, §3.5.1)
│   │   │   ├── workload.py             Rule-based capacity flag green/amber/red (FR-02, FR-13)
│   │   │   ├── trends.py               Rolling average + linear trend line insights (FR-14)
│   │   │   ├── cbi.py                  CBI personal-burnout scoring 0-100 (FR-15, Table 3.5)
│   │   │   ├── burnout_model.py        Loads the trained model, predicts risk + factors (FR-08)
│   │   │   └── recommendations.py      Tips per risk level (FR-09)
│   │   └── routes/                 One file per feature (Flask Blueprints)
│   │       ├── users.py            /api/users/profile
│   │       ├── tasks.py            /api/tasks           (FR-01)
│   │       ├── wellness.py         /api/wellness/mood, /sleep (FR-03, FR-04)
│   │       ├── journal.py          /api/journal         (FR-05, never analysed)
│   │       ├── assessment.py       /api/assessment/cbi  (FR-15 → FR-08)
│   │       ├── burnout.py          /api/burnout/latest
│   │       ├── pomodoro.py         /api/pomodoro/sessions (FR-12)
│   │       ├── workload.py         /api/workload        (calendar colours)
│   │       ├── gamification.py     /api/gamification/state
│   │       └── dashboard.py        /api/dashboard, /api/trends
│   ├── ml/
│   │   ├── generate_synthetic_data.py   Builds ml/data/synthetic_burnout.csv (§3.8)
│   │   ├── train_model.py               Trains + prints accuracy/precision/recall/F1 (§3.9)
│   │   ├── data/synthetic_burnout.csv
│   │   └── models/
│   │       ├── burnout_model.joblib     The trained model the API loads
│   │       └── metrics.json             Numbers for your report
│   └── tests/                      pytest: TC-02, 03, 04, 05, 06, 10, 11, 12
│       ├── conftest.py
│       ├── test_gamification.py
│       ├── test_services.py
│       └── test_api.py
│
└── mobile/                         ── Flutter app ──
    ├── pubspec.yaml
    ├── analysis_options.yaml
    ├── lib/
    │   ├── main.dart               Firebase init + runApp
    │   ├── app.dart                MaterialApp + theme
    │   ├── firebase_options.dart   ⚠ placeholder; `flutterfire configure` overwrites it (step 3)
    │   ├── core/
    │   │   ├── config.dart         API URL (emulator / phone), Pomodoro 25/5
    │   │   ├── theme.dart          Colours (match these to your Figma)
    │   │   ├── api_client.dart     HTTP + Firebase token + error handling
    │   │   ├── cache.dart          Cached risk level for offline (TC-07)
    │   │   └── dates.dart
    │   ├── models/                 task, watering_result, garden_state, burnout_result,
    │   │                           journal_entry, dashboard_data
    │   ├── services/
    │   │   ├── auth_service.dart   Email/password, Google, reset, logout (FR-11)
    │   │   └── willow_api.dart     One method per API endpoint
    │   ├── widgets/
    │   │   ├── common.dart         SectionCard, RiskPill, AsyncView
    │   │   └── watering_feedback.dart  "+2 water" snackbar, stage-up / badge dialog
    │   └── features/
    │       ├── auth/               auth_gate, login, signup, forgot_password
    │       ├── onboarding/         Willow intro → capacity → baseline CBI
    │       ├── shell/main_shell.dart   Bottom nav: Home · Tasks · Calendar · Garden · More
    │       ├── dashboard/          Risk + today's check-ins + tree + tasks + trends
    │       ├── tasks/              task_list_screen, task_form_sheet
    │       ├── calendar/           Month grid coloured by workload
    │       ├── pomodoro/           Focus timer (opened from a task)
    │       ├── wellness/           mood_checkin, sleep_log, cbi_assessment
    │       ├── journal/            journal_screen, journal_editor_screen
    │       ├── garden/             garden_screen, willow_tree_painter (draws the tree)
    │       ├── insights/           risk_detail_screen (factors + recommendations)
    │       ├── resources/          Support resource directory (FR-10)
    │       └── more/               Menu, capacity setting, log out
    └── test/
        ├── models_test.dart
        └── widget_test.dart
```

---

## 2. Firebase setup (once)

1. Go to <https://console.firebase.google.com> and **create a project** called `willow`.
2. **Authentication → Sign-in method:** enable **Email/Password** and **Google**.
3. **Firestore Database → Create database** (start in production mode, region `asia-southeast1`).
4. **Project settings → Service accounts → Generate new private key.** Save it as
   `backend/serviceAccountKey.json`. It's git-ignored; never upload it.
5. Deploy the rules and indexes (needs Node.js):
   ```bash
   npm install -g firebase-tools
   firebase login
   cd firebase
   firebase use --add            # pick your project
   firebase deploy --only firestore
   ```
   *(If you skip this, the first query that needs an index fails with a Firestore error containing a link. Click it to create the index.)*

## 3. Run the backend (Flask API)

```bash
cd backend
python -m venv .venv
# Windows:  .venv\Scripts\activate      macOS/Linux:  source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env              # Windows: copy .env.example .env

python ml/generate_synthetic_data.py   # already included, re-run any time
python ml/train_model.py               # prints the metrics for your report
pytest                                 # 20 tests should pass
python run.py                          # → http://localhost:5000/api/health
```

**Postman testing without the app:** set `DEV_AUTH_BYPASS=1` in `.env`, then send the header
`Authorization: Bearer dev-test-user`. Turn it back to `0` afterwards.

## 4. Run the mobile app (Flutter)

```bash
cd mobile
flutter create --org com.willow --project-name willow --platforms android,ios .
#   ↑ generates the android/ and ios/ folders; it keeps the existing lib/ and test/ files

flutter pub get

dart pub global activate flutterfire_cli
flutterfire configure              # pick your Firebase project → overwrites the placeholder lib/firebase_options.dart

flutter run
```

* **Android emulator:** works as-is (the app calls `http://10.0.2.2:5000/api`, which is your laptop).
* **Real phone:** connect it to the same Wi-Fi as your laptop, find your laptop's IP (`ipconfig` / `ifconfig`) and run
  `flutter run --dart-define=API_BASE_URL=http://<laptop-ip>:5000/api`
* **Google login on Android:** run `cd android && ./gradlew signingReport`, copy the **SHA-1**, and add it in
  Firebase → Project settings → your Android app → *Add fingerprint*. Then run `flutterfire configure` again.
* **Plain `http://` on Android:** if Android blocks it, add `android:usesCleartextTraffic="true"` to the
  `<application>` tag in `android/app/src/main/AndroidManifest.xml` (for local development only; use HTTPS when you deploy).
* If `flutter pub get` complains about versions, run `flutter pub upgrade --major-versions`.

In VS Code you can use the **Run and Debug** panel → **"Run API + App"** to start both together.

---

## 5. API reference

All endpoints are under `/api` and need `Authorization: Bearer <Firebase ID token>`.
Send `date` (YYYY-MM-DD, the user's local day) with logging requests.

| Method | Endpoint | Body / query | Notes |
|---|---|---|---|
| GET | `/health` | — | No auth |
| POST/GET/PATCH | `/users/profile` | `name`, `dailyTaskCapacity`, `onboardingComplete` | |
| GET | `/tasks` | `?from&to&status` | |
| POST | `/tasks` | `title, dueDate, priority, size` | |
| PATCH | `/tasks/<id>` | any field, `status: done` | Done → **+1 water** (max 3/day) |
| DELETE | `/tasks/<id>` | | |
| POST | `/wellness/mood` | `dailyMoodScore 1-5` | **+2 water** once/day |
| POST | `/wellness/sleep` | `sleepHours, sleepQuality 1-5` | **+2 water** once/day |
| GET | `/wellness/today`, `/wellness/logs` | `?date`, `?from` | |
| GET/POST | `/journal` | `text` | **+2 water** once/day, never analysed |
| DELETE | `/journal/<id>` | | |
| GET | `/assessment/cbi/questions` | | 6 items + 5-point scale |
| POST | `/assessment/cbi` | `answers: [0-4 ×6]` | Scores CBI → runs model → saves `burnoutScores` |
| GET | `/burnout/latest` | | Latest risk + recommendations |
| POST | `/burnout/recalculate` | | Re-run with this week's data |
| POST/GET | `/pomodoro/sessions` | `durationMinutes, taskId?` | |
| GET | `/workload` | `?from&to` | Per-day `load, capacity, flag` |
| GET | `/gamification/state` | `?date` | Tree, streak, badges, weekly challenges |
| GET | `/dashboard` | `?date` | Everything the home screen needs |
| GET | `/trends` | `?date&days=14` | Series + insights |

## 6. Firestore collections (Proposal Table 3.4)

| Collection | Doc ID | Key fields |
|---|---|---|
| `users` | uid | name, email, createdAt, dailyTaskCapacity, onboardingComplete |
| `tasks` | auto | userId, title, dueDate, status, priority, size, completedDate |
| `wellnessLogs` | `uid_YYYY-MM-DD` | userId, date, dailyMoodScore, sleepHours, sleepQuality |
| `journalEntries` | auto | userId, date, text, createdAt |
| `burnoutScores` | auto | userId, entryTimestamp, aggregateWeeklyCbiScore, riskClassificationCategory, specificContributingVariables |
| `gamificationState` | uid | streakDays, waterLevel, dailyWaterPoints, treeStage, leafHealth, achievementBadges[] |
| `focusSessions` | auto | userId, taskId, durationMinutes, date (Pomodoro productivity data, **add to Table 3.4**) |

## 7. Design decisions worth putting in your report

* **Tree stages:** Sprout (0) → Sapling (3 fully watered days) → Young Willow (7) → Mature Willow (14) → Grand Willow (30).
* **Neglect:** after 2+ missed days past the sprout stage, `leafHealth` drops 0.15/day (min 0.3); progress is never reset.
* **Workload flag:** green < 75% of capacity, amber 75-100%, red > 100%.
* **CBI scoring:** 0/25/50/75/100 per answer, averaged; bands < 50 low, 50-74 moderate, ≥ 75 high.
* **Classifier inputs:** CBI score, 7-day avg sleep hours & quality, workload ratio, tasks completed, focus sessions.
  Daily mood and journal are **not** inputs (§3.8). Baseline on synthetic data: ~90% accuracy, macro-F1 ≈ 0.90.
* **Fallback:** if the model file is missing the API uses a transparent rule-based score; if the API is down
  the app shows the cached risk level (TC-07).
