"""Verifies the Firebase ID token the Flutter app sends with every request (FR-11, NFR Security)."""
from functools import wraps

from firebase_admin import auth as fb_auth
from flask import current_app, g, request

from .errors import ApiError
from .firebase import init_firebase


def require_auth(view):
    @wraps(view)
    def wrapper(*args, **kwargs):
        header = request.headers.get("Authorization", "")
        if not header.startswith("Bearer "):
            raise ApiError("Missing auth token", 401)
        token = header.split(" ", 1)[1].strip()

        # Local Postman testing only: "Bearer dev-alice" -> uid "alice"
        if current_app.config.get("DEV_AUTH_BYPASS") and token.startswith("dev-"):
            g.uid = token[4:]
        else:
            init_firebase()
            try:
                decoded = fb_auth.verify_id_token(token)
            except Exception:
                raise ApiError("Invalid or expired token", 401)
            g.uid = decoded["uid"]
        return view(*args, **kwargs)

    return wrapper
