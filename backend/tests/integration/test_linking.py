def test_caregiver_access_requires_a_link_and_repeated_link_is_idempotent(api, patient):
    elderly_id = api.get("/api/v1/elderly/me/profile").json()["id"]
    assert api.get("/api/v1/caregiver/portal").status_code == 403

    response = api.post("/api/v1/auth/register/caregiver", json={
        "full_name": "Test Caregiver",
        "phone": "+12025550103",
        "relationship_to_elder": "Family",
        "password": "fixture-only",
    })
    assert response.status_code == 201
    api.headers["Authorization"] = "Bearer " + response.json()["access_token"]
    vitals = f"/api/v1/vitals/latest?elderly_id={elderly_id}"
    assert api.get(vitals).status_code == 403
    assert api.get("/api/v1/caregiver/portal").json()["linked_elders"] == []

    for _ in range(2):
        link = api.post("/api/v1/caregiver/link-by-code", json={"linking_code": patient["linking_code"]})
        assert link.json()["elderly_id"] == elderly_id
    cards = api.get("/api/v1/caregiver/portal").json()["linked_elders"]
    assert [card["id"] for card in cards] == [elderly_id]
    assert api.get(vitals).status_code == 200
    assert api.post("/api/v1/triage/generate-token").status_code == 403
