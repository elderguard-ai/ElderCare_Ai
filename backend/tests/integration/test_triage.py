ROOT = "/api/v1/triage"


def test_replacement_and_revocation_protect_both_summary_formats(api, patient, registration):
    first = api.post(f"{ROOT}/generate-token").json()
    old = first["qr_token"]
    assert first["qr_url"].endswith(f"/qr/{old}")
    new = api.post(f"{ROOT}/generate-token").json()["qr_token"]
    assert old != new

    # Clinic staff follow the link without a patient login.
    auth = api.headers.pop("Authorization")
    assert api.get(f"{ROOT}/summary/unknown").status_code == 404
    assert api.get(f"{ROOT}/summary/{old}").status_code == 403
    assert api.get(f"/qr/{old}").status_code == 403
    summary = api.get(f"{ROOT}/summary/{new}").json()
    assert summary["patient_name"] == registration["full_name"]
    assert summary["allergies"] == registration["allergies"]
    assert "linking_code" not in summary
    page = api.get(f"/qr/{new}")
    assert page.status_code == 200
    assert registration["full_name"] in page.text
    assert patient["linking_code"] not in page.text

    revoke = api.post(f"{ROOT}/revoke", headers={"Authorization": auth})
    assert revoke.json()["revoked"] == 1
    assert api.get(f"{ROOT}/summary/{new}").status_code == 403
    assert api.get(f"/qr/{new}").status_code == 403
