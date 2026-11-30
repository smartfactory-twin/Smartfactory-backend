from .settings import *  # noqa

# ─── Base de données SQLite en mémoire pour les tests ──────────────────────
DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.sqlite3',
        'NAME': BASE_DIR / 'db_test.sqlite3',
    }
}

# ─── Email en mémoire pour inspecter mail.outbox dans les tests ───────────
EMAIL_BACKEND = 'django.core.mail.backends.locmem.EmailBackend'

# ─── Durée de validité du token de réinitialisation (1 heure) ─────────────
PASSWORD_RESET_TIMEOUT = 3600

# ─── Throttling assoupli en test (les tests cumulent des appels sur localhost) ──
REST_FRAMEWORK['DEFAULT_THROTTLE_RATES'] = {
    'anon': '1000/hour',
    'user': '1000/hour',
    # Le suite d'API complète dépasse 1 000 connexions simulées par minute.
    # Garder le throttling actif en production, mais éviter les 429 artificiels en test.
    'login': '100000/min',
    'password_reset': '1000/hour',
    'voice_agent': '1000/min',
    'voice_transcribe': '1000/min',
    'voice_session_transcribe': '1000/min',
}
