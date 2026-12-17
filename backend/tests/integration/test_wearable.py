def test_paired_device_stores_only_valid_readings_and_updates_battery(api, patient):
    device = "00:11:22:33:44:55"
    batch = {
        "device_id": device,
        "battery_level": 37,
        "readings": [
            {"metric_type": "heart_rate", "value": 74},
            {"metric_type": "spo2", "value": 105},
        ],
    }
    assert api.post("/api/v1/vitals/telemetry", json=batch).status_code == 403
    pair = api.post("/api/v1/devices/pair", json={"mac_address": device, "device_name": "Test band"})
    assert pair.json()["mac_address"] == device
    result = api.post("/api/v1/vitals/telemetry", json=batch).json()
    assert result["accepted"] == 1
    assert len(result["rejected"]) == 1
    assert result["incident_id"] is None

    latest = api.get("/api/v1/vitals/latest").json()
    assert float(latest["heart_rate"]["value"]) == 74
    assert latest["heart_rate"]["is_stale"] is False
    assert latest["spo2"]["measured_at"] is None
    assert api.get("/api/v1/devices/my-device").json()["battery_level"] == 37
