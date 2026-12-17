ROOT = "/api/v1/medications"
DOSE = {
    "name": "Example A",
    "dosage": "1 tablet",
    "schedule_period": "Morning",
    "scheduled_time": "08:30:00",
}


def test_bad_create_and_update_values_leave_schedule_intact(api, patient):
    invalid = [
        {"scheduled_time": value}
        for value in ("24:00", "10:60", "10:00:71", "10:00:00:01", "10:x", None)
    ]
    invalid.extend([{"name": "  "}, {"dosage": ""}, {"name": None}, {"frequency": None}])
    for change in invalid:
        response = api.post(ROOT, json={**DOSE, **change})
        assert response.status_code == 422, change
    assert api.get(f"{ROOT}/my-schedule").json() == []

    created = api.post(ROOT, json={**DOSE, "name": "  Example A  "})
    assert created.status_code == 201
    item = created.json()
    assert item["name"] == DOSE["name"]
    assert item["time"] == "08:30 AM"
    url = f"{ROOT}/{item['id']}"
    for change in invalid:
        assert api.put(url, json=change).status_code == 422, change
    updated = api.put(url, json={"instruction": "Test instruction"}).json()
    assert updated["name"] == item["name"]
    assert updated["time"] == item["time"]
    assert updated["instruction"] == "Test instruction"
