# Flutter UI review guide

Use these 27 checks to review the integrated app. The expected results are acceptance criteria. The five [source findings](#findings-to-reproduce) are starting points for testing. No runtime results have been recorded.

## Test setup

- Use an integrated checkout of `develop` with the Flutter entry point, app state and services. The UI branch alone lacks these dependencies. From `frontend/`, run `flutter pub get`, then `flutter run` with a test device.
- For checks that require simulated scans, fake time or service responses, use a test harness or mark them blocked. This guide does not include a harness.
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
| H8 | Supply doses on different dates. Change tabs and toggle one visible dose. | The tab changes the list and the toggle passes the correct medication ID. See F5. |
| H9 | Compare fixtures with three of four doses taken and two of four taken, all other doses missed. | The summary changes from 75% to 50% and the missed count increases from one to two. |
| H10 | Delay the hospital URL response for a fictional profile. Inspect the QR before and after the response, then request a refresh. | No raw patient details or linking code are exposed. The ready QR encodes the expected URL. Refresh feedback matches the response. See F4. |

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

## Findings to reproduce

These observations refer to the source at `77b06c4`. Recheck them against the build under test before reporting a failure.

| ID | Evidence | How to verify a fix |
|---|---|---|
| F1 | The [catalog](lib/screens/gallery/screen_catalog_sheet.dart#L89) says 15 seconds. The [fall screen](lib/screens/emergency/fall_detected_countdown_screen.dart#L25) starts at 25 and [scales progress by 25](lib/screens/emergency/fall_detected_countdown_screen.dart#L110). | Compare the catalog label, initial timer and progress with the configured deadline. Repeat E2. |
| F2 | [Welcome](lib/screens/onboarding/welcome_registration_screen.dart#L319) links to sign-in. The [catalog](lib/screens/gallery/screen_catalog_sheet.dart) has no direct sign-in entry. | Open Sign In from both locations and compare the forms using A2 and A3. |
| F3 | The [history filter](lib/screens/elderly/health_history_screen.dart#L113-L145) updates the selected chip. The list still uses all entries for its count and row lookup. | Repeat H7 with two categories and a third category with no entries. Expect an empty list for the third. |
| F4 | The [QR refresh handler](lib/screens/elderly/hospital_qr_code_screen.dart#L166-L177) shows success without requesting a new value. The [initial display](lib/screens/elderly/hospital_qr_code_screen.dart#L117) can fall back to [profile text](lib/screens/elderly/hospital_qr_code_screen.dart#L17-L25). | Repeat H10 with a slow response and then a failed response. Check that success is only shown after a successful refresh. |
| F5 | The [medicines tabs](lib/screens/elderly/my_medicines_screen.dart#L109-L142) update the active tab, but every tab reads the same list. | Repeat H8 across Today, Upcoming and History. Compare the IDs in each list with the dated test records. |

## Record a run

Copy this table into a test report or PR review. Add one row per check performed and note missing fixtures or device access for blocked checks. A source observation alone does not establish a runtime pass or failure.

| Check | Build SHA | Device and OS | Role and fixture | Observed result | Status | Evidence or issue |
|---|---|---|---|---|---|---|
|  |  |  |  |  | Not run |  |
