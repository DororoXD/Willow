import logging

from flask import Flask, jsonify
from werkzeug.exceptions import HTTPException
from flask_cors import CORS

from .config import Config
from .errors import ApiError


def create_app(config_class=Config) -> Flask:
    app = Flask(__name__)
    app.config.from_object(config_class)
    CORS(app)

    from .routes import (
        assessment, burnout, dashboard, gamification, insights, journal,
        pomodoro, tasks, users, wellness, workload,
    )

    for module in (users, tasks, wellness, journal, assessment, burnout,
                   pomodoro, workload, gamification, dashboard, insights):
        app.register_blueprint(module.bp, url_prefix="/api")

    @app.get("/api/health")
    def health():
        return jsonify(status="ok", service="willow-api")

    @app.errorhandler(ApiError)
    def handle_api_error(err: ApiError):
        return jsonify(error=err.message), err.status

    @app.errorhandler(404)
    def not_found(_):
        return jsonify(error="Not found"), 404

    @app.errorhandler(HTTPException)
    def http_error(err: HTTPException):
        return jsonify(error=err.description), err.code

    @app.errorhandler(Exception)
    def server_error(err: Exception):
        logging.getLogger("willow").exception("Unhandled error")
        msg = "Something went wrong on the server"
        if app.debug:
            msg += f": {type(err).__name__}: {err}"
        return jsonify(error=msg), 500

    return app