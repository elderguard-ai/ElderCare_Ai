# API integration tests

Run these commands from `backend/` in a Python 3.12 virtual environment.

```sh
python -m pip install -r requirements-dev.txt
python -m pytest -q tests/integration
```

Each test uses FastAPI's in-process client. The [fixtures](conftest.py) create a fresh SQLite database, replace the request database dependency and select the log-only push sender. Tests register fictional users through the public API. They require no seed data, live wearable, server process or push credentials.

| Test module | What to check when it fails |
|---|---|
| [Registration](test_registration.py) | Match the token and stored patient profile. Check age boundaries and duplicate phone handling. |
| [Linking](test_linking.py) | Compare caregiver access before and after linking. Retrying the same code should leave one portal card. |
| [Wearable](test_wearable.py) | Check pairing, the accepted reading, rejection of an impossible value and the device battery. |
| [Incidents](test_incidents.py) | Check countdown reuse, false alarms and immediate manual SOS dispatch. |
| [Triage](test_triage.py) | Follow both the public JSON and printable HTML links after replacement and revocation. |
| [Medications](test_medications.py) | Check validation on creation and update, then compare today's schedule with retained adherence records. |

## Extending the suite

Use `api` alone for anonymous requests. Request `patient` to register a patient and set the client's bearer header. Remove that header before testing anonymous access. Prefer assertions on a subsequent read so a successful write response alone cannot hide a persistence error.

The database override applies to routes that depend on `get_db`. The health endpoint and scripts that access the global engine directly fall outside it. The existing [backend smoke tests](../test_backend.py) require a separate disposable database with demo records. Run the complete suite with the repository's CI setup to include those checks against MySQL. Keep physical device and message delivery checks separate.
