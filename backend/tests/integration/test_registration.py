def test_profile_matches_registration_and_duplicate_is_rejected(api, patient, registration):
    assert patient["role"] == "elderly"
    assert patient["linking_code"]
    assert api.get("/api/v1/auth/me").json()["id"] == patient["user_id"]
    profile = api.get("/api/v1/elderly/me/profile").json()
    assert profile["linking_code"] == patient["linking_code"]
    assert profile["age"] == registration["age"]
    assert profile["emergency_contacts"][0]["phone"] == registration["emergency_contact_phone"]

    duplicate = api.post("/api/v1/auth/register/elderly", json=registration)
    assert duplicate.status_code == 409


def test_registration_rejects_underage_patient_without_reserving_phone(api, registration):
    payload = {**registration, "age": 39}
    assert api.post("/api/v1/auth/register/elderly", json=payload).status_code == 422
    payload["age"] = 40
    assert api.post("/api/v1/auth/register/elderly", json=payload).status_code == 201
