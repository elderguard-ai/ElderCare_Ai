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


def test_dose_correction_updates_adherence_and_deactivation_keeps_history(api, patient):
    first = api.post(ROOT, json=DOSE).json()["id"]
    second = api.post(ROOT, json={**DOSE, "name": "Example B", "scheduled_time": "09:00"}).json()["id"]
    assert [item["id"] for item in api.get(f"{ROOT}/my-schedule").json()] == [first, second]
    for med_id in (first, second):
        assert api.post(f"{ROOT}/{med_id}/confirm-dose?taken=true").json()["is_taken"]
    assert api.get(f"{ROOT}/adherence").json()["adherence_percentage"] == 100

    correction = api.post(f"{ROOT}/{second}/confirm-dose?status=skipped")
    assert correction.json()["dose_status"] == "skipped"
    schedule = api.get(f"{ROOT}/my-schedule").json()
    assert [item["status"] for item in schedule] == ["taken", "skipped"]
    summary = api.get(f"{ROOT}/adherence").json()
    assert summary["adherence_percentage"] == 50
    assert summary["total_doses_this_week"] == 2
    assert summary["missed_doses_this_week"] == 1

    assert api.delete(f"{ROOT}/{second}").status_code == 204
    assert [item["id"] for item in api.get(f"{ROOT}/my-schedule").json()] == [first]
    assert api.get(f"{ROOT}/adherence").json() == summary
