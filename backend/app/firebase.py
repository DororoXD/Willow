import json
import os

import firebase_admin
from firebase_admin import credentials, firestore

_db = None


def init_firebase():
    if not firebase_admin._apps:
        raw = os.getenv("FIREBASE_CREDENTIALS_JSON")
        key_path = os.getenv("GOOGLE_APPLICATION_CREDENTIALS")
        if raw:
            cred = credentials.Certificate(json.loads(raw))
        elif key_path:
            cred = credentials.Certificate(key_path)
        else:
            cred = credentials.ApplicationDefault()
        firebase_admin.initialize_app(cred)


def get_db():
    global _db
    if _db is None:
        init_firebase()
        _db = firestore.client()
    return _db