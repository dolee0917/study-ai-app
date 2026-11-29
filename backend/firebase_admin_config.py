"""Lazy Firebase Admin configuration for future authenticated endpoints."""

import logging
import os
from threading import Lock

import firebase_admin
from firebase_admin import credentials


class FirebaseConfigurationError(RuntimeError):
    """Firebase authentication is unavailable because configuration failed."""


_logger = logging.getLogger(__name__)

_APP_NAME = "study-ai-auth"
_initialization_lock = Lock()


def get_firebase_app():
    """Return the configured app or raise without exposing credential details."""
    project_id = os.getenv("FIREBASE_PROJECT_ID", "").strip()
    credential_path = os.getenv("GOOGLE_APPLICATION_CREDENTIALS", "").strip()
    _logger.warning("Firebase config: project_id_present=%s credentials_env_present=%s",
                    bool(project_id), bool(credential_path))
    if credential_path:
        _logger.warning("Firebase config: credential_file_exists=%s credential_file_readable=%s",
                        os.path.isfile(credential_path), os.access(credential_path, os.R_OK))
    else:
        _logger.warning("Firebase config: credential_file_exists=unknown credential_file_readable=unknown")
    if not project_id:
        _logger.warning("Firebase initialization failed: stage=project_config exception=FirebaseConfigurationError")
        raise FirebaseConfigurationError("Firebase project configuration is missing.")

    with _initialization_lock:
        stage = "get_app"
        try:
            try:
                app = firebase_admin.get_app(_APP_NAME)
            except ValueError:
                stage = "adc"
                credential = credentials.ApplicationDefault()
                google_credential = credential.get_credential()
                _logger.warning("Firebase config: adc_acquired=true")
                stage = "credential_project_check"
                credential_project = getattr(google_credential, "project_id", None)
                _logger.warning("Firebase config: credential_project_match=%s",
                                credential_project == project_id if credential_project else "unknown")
                if credential_project and credential_project != project_id:
                    raise FirebaseConfigurationError("Firebase project configuration does not match.")
                stage = "initialize_app"
                app = firebase_admin.initialize_app(
                    credential, {"projectId": project_id}, name=_APP_NAME
                )

            stage = "app_project_check"
            _logger.warning("Firebase config: app_project_match=%s", app.project_id == project_id)
            if app.project_id != project_id:
                raise FirebaseConfigurationError("Firebase project configuration does not match.")
            _logger.warning("Firebase Admin initialization: success")
            return app
        except FirebaseConfigurationError as exc:
            _logger.warning("Firebase initialization failed: stage=%s exception=%s", stage, type(exc).__name__)
            raise
        except Exception as exc:
            if stage == "adc":
                _logger.warning("Firebase config: adc_acquired=false")
            _logger.warning("Firebase initialization failed: stage=%s exception=%s", stage, type(exc).__name__)
            raise FirebaseConfigurationError("Firebase Admin initialization failed.") from None
