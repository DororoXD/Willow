"""Entry point: `python run.py` starts the Willow API on http://0.0.0.0:5000"""
import os

from dotenv import load_dotenv

load_dotenv()

from app import create_app  # noqa: E402  (load .env before the app reads config)

app = create_app()

if __name__ == "__main__":
    app.run(
        host="0.0.0.0",  # so the Android emulator / a phone on the same Wi-Fi can reach it
        port=int(os.getenv("PORT", 5000)),
        debug=os.getenv("FLASK_DEBUG", "0") == "1",
    )
