# Willow 🌿

**A smart wellness and burnout prevention app for students and working professionals.**

Most apps help you either get work done or look after your wellbeing, but not both. Willow brings them together: it tracks your workload, mood and sleep in one place, checks in on your burnout risk each week, and lets you grow a virtual willow tree by taking care of yourself.

## Try it

* **Web app:** https://willow-app-2026-fa499.web.app (works on Android, iPhone and desktop)
* **Android:** install the APK provided with this project

The server may take up to a minute to wake up the first time you open the app.

## Features

* **Task manager and calendar:** plan your tasks and see which days are overloaded, coloured green, amber or red against your daily capacity
* **Daily check-ins:** log your mood and sleep in under a minute
* **Private journal:** a space for your thoughts that is never read or analysed
* **Weekly burnout check-in:** six short questions based on the Copenhagen Burnout Inventory
* **Burnout risk prediction:** a machine learning model estimates your risk as low, moderate or high, and explains what's contributing to it
* **Personal suggestions and weekly summary:** tips based on your own data, plus early warnings when things start slipping
* **Focus timer:** a Pomodoro timer for focused work sessions
* **Grow your willow:** every check-in, journal entry and completed task waters your tree, which grows through six stages, with streaks, badges and weekly challenges
* **Support resources:** quick access to help if you need it

## Built with

* **Flutter** for the Android and web app
* **Python Flask** for the API
* **Firebase** for login and data storage
* **scikit-learn** for the burnout prediction model (Random Forest)

## Project structure

```
Willow/
├── backend/     Flask API, burnout prediction model and tests
├── mobile/      Flutter app (Android and web)
└── firebase/    Database security rules
```

## Please note

* Willow is a **self-awareness tool, not a medical diagnosis**. If you're struggling, please reach out to a professional or use the support resources in the app.
* The burnout model was trained on research-based **synthetic data** and has not yet been validated with real users.
* Your data is private: only you can see your own entries.