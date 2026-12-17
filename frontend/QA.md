# Flutter UI review guide

Use these 27 checks to review the integrated app. The [regression checks](#regression-checks) connect the five original review findings to their current behavior. Record manual results independently of automated test results.

## Test setup

- From `frontend/`, run `flutter pub get`, `flutter analyze` and `flutter test`. Use `flutter run` with a test device for the manual review.
- On a small screen, increase the system text size and enable TalkBack or VoiceOver. Confirm that navigation announces the selected destination and registration announces each step once. Check that disabled buttons cannot activate.
- For checks that require simulated scans, fake time or service responses, use a test harness or mark them blocked. The [widget tests](test/) isolate individual controls. They do not simulate the physical wearable.
- Use fictional profiles, an isolated backend and test data. Replace SMS, push and contact actions with test doubles before exercising emergency flows. Skip any alert test if delivery cannot be isolated.
- For each check, record the commit, device, test account role, observed result and status (pass, fail, blocked or not run). Use anonymized screenshots and omit credentials, QR tokens and phone numbers.

## Accounts and navigation

| ID | Action | Expected result |
|---|---|---|
| A1 | Launch signed out, then with each saved role. Press Back after startup. | Welcome, elderly dashboard and caregiver portal open for the respective sessions. Back does not reopen the splash screen. |
| A2 | Enter each registration flow from Welcome, go back, then select Sign In. | Each route opens the correct form. The returning-user option remains available. |
| A3 | Submit blank sign-in fields, then a rejected test login. | The form explains each error and re-enables submission after the failed request. |
| A4 | Enter birthdays giving ages 39, 40, 120 and 121 with all other fields valid. | The age check accepts 40 and 120 and rejects 39 and 121. |
| A5 | Select a condition and edit the doctor field. Inspect the draft passed to the next step. | The draft retains the selected conditions, allergies and edited doctor name. |
| A6 | Try a one-character emergency contact name, then a number with fewer than seven digits. | Each invalid entry blocks registration before device pairing. |
| A7 | Clear the optional caregiver email and linking code and inspect the mock registration request. | The payload omits both empty fields and retains the selected relationship. |
| A8 | Cancel a server address edit, then submit an invalid address. | Neither attempt changes the server. Invalid input shows a correction prompt. |
| A9 | Advance through all three registration screens. | Step labels, completed markers and connector colors match the current step. |

## Wearable and health screens

| ID | Action | Expected result |
|---|---|---|
| H1 | Supply simulated devices A (-75 dBm) and B (-45 dBm). Tap A after sorting. | B appears first. Pairing uses device A’s ID. |
| H2 | Trigger the simulated vibration on the pairing confirmation screen and continue home. | The busy state clears. Back does not restart the pairing flow. |
| H3 | Start the locate action, leave before its delayed reset, then return. | There is no update to disposed state. The locate control remains usable. |
| H4 | Open vitals, medicines, settings and alerts separately from the dashboard. | Each shortcut opens the correct view and Back returns to the expected dashboard state. |
| H5 | Load pulse 74, oxygen 98 and temperature 36.6 in a test fixture. | The cards show the right values in BPM, % and °C, with a working route to trends. |
| H6 | Switch among the three trend metrics, then open full history. | Chart labels and units follow the selected metric. The history route opens. |
| H7 | Select Heart Rate, SpO₂, Alerts and All Logs in turn. | Each category limits the rows shown. All Logs restores the full set. See F3. |
| H8 | Load one taken and one untaken dose for today. Change filters and confirm a dose. Repeat with a failed request. | The selected ID is sent once. A successful change moves the dose between filters. Failure preserves the old status and offers feedback. See F5. |
| H9 | Compare two and three confirmed doses out of four. Open the sample report. | Today's count changes from 2 of 4 to 3 of 4. The separate adherence preview is labeled as demo data. |
| H10 | Delay the hospital URL response, then request a refresh. Simulate failure and retry. | Only a returned hospital URL is encoded. The old QR disappears while waiting and stays hidden on error. See F4. |

## Emergency and caregiver screens

| ID | Action | Expected result |
|---|---|---|
| E1 | With alert delivery mocked, release SOS before three seconds, then complete a second hold. | Progress reverses on the first attempt. The second produces one mock request. |
| E2 | Advance a fake clock to the final countdown second, cancel, then advance past the deadline. | Cancellation prevents escalation. Check the displayed duration against F1. |
| E3 | Render the confirmation page for both values of `isFallEvent`. | The messages distinguish a fall from manual SOS. Returning home clears the emergency route. |
| E4 | Load two fictional incidents, filter the log and open one entry. | Details match the selected incident. Back returns to the log. |
| C1 | Visit linked profiles, alerts and settings from the caregiver portal. | Each tab opens the correct destination for the caregiver role. |
| C2 | Open and dismiss the add-profile dialog without submitting a code. | The linked list stays unchanged and no success message appears. |
| C3 | From a linked test profile, open medicines and trends separately. | Both screens retain the same patient context. |
| C4 | Toggle fall, vital and medication notifications one at a time. | Each switch changes independently without affecting the other two. |

## Regression checks

| ID | Original issue | Check on this branch |
|---|---|---|
| F1 | Gallery and fall countdown durations disagreed. | Compare the [catalog](lib/screens/gallery/screen_catalog_sheet.dart) with the [countdown](lib/screens/emergency/fall_detected_countdown_screen.dart). Both should start from 25 seconds. Repeat E2 with alerts mocked. |
| F2 | The catalog lacked direct sign-in. | Open Sign In from Welcome and the catalog. Repeat A2 and A3 on both routes. |
| F3 | Selecting a history category left every row visible. | Repeat H7 with the [history fixtures](test/health_history_test.dart). Confirm a flagged reading appears in both its metric and Alerts. |
| F4 | Refresh showed success without replacing the link. | Repeat H10 using the [QR panel test](test/hospital_qr_test.dart). The [API test](../backend/tests/integration/test_triage.py) separately checks that the old link stops working. |
| F5 | Medicine tabs showed the same list. | Repeat H8 with the [daily schedule tests](test/daily_medicines_test.dart). Today includes all returned doses. Taken and Not taken use the API's `is_taken` flag. Not taken can include skipped or missed items. |

## Record a run

Copy this table into a test report or PR review. Add one row per check performed and note missing fixtures or device access for blocked checks. A source observation alone does not establish a runtime pass or failure.

| Check | Build SHA | Device and OS | Role and fixture | Observed result | Status | Evidence or issue |
|---|---|---|---|---|---|---|
|  |  |  |  |  | Not run |  |
