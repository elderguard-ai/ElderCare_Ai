ROOT = "/api/v1/emergencies"


def test_repeated_fall_shares_countdown_until_cancelled(api, patient):
    payload = {"impact_force_g": 3.5, "location_text": "Test room"}
    fall = api.post(f"{ROOT}/fall-detected", json=payload).json()
    assert fall["status"] == "active_countdown"
    assert fall["escalate_at"]
    assert fall["notifications"] == []
    repeat = api.post(f"{ROOT}/fall-detected", json=payload).json()
    assert repeat["id"] == fall["id"]

    incident = f"{ROOT}/{fall['id']}"
    assert api.post(f"{incident}/cancel").json()["incident_status"] == "false_alarm"
    closed = api.get(f"{incident}/status").json()
    assert closed["status"] == "false_alarm"
    assert closed["resolved_at"]
    assert closed["notifications"] == []
    assert len(api.get(f"{ROOT}/logs").json()) == 1


def test_manual_sos_skips_countdown_and_can_be_resolved(api, patient):
    sos = api.post(f"{ROOT}/sos", json={"location_text": "Test hall"}).json()
    assert sos["status"] == "dispatched"
    resolved = api.post(f"{ROOT}/{sos['id']}/resolve").json()
    assert resolved["status"] == "resolved"
    assert resolved["resolved_at"]
    assert resolved["location_text"] == "Test hall"
