import 'dart:async';

import 'package:flutter/material.dart';
import '../models/vital_metric.dart';
import '../models/medication.dart';
import '../models/emergency_event.dart';
import '../models/user_profile.dart';
import '../core/constants/app_assets.dart';
import '../core/navigation/app_navigator.dart';
import '../screens/emergency/fall_detected_countdown_screen.dart';
import '../services/ble/ble_protocol.dart';
import '../services/ble/wearable_ble_service.dart';
import '../models/registration_draft.dart';
import '../services/api_config.dart';
import '../services/auth_session.dart';
import '../services/elderguard_api_service.dart';
import '../services/emergency_sms_service.dart';

enum AppUserRole { elderly, caregiver }

class MockAppState extends ChangeNotifier {
  static final MockAppState _instance = MockAppState._internal();
  factory MockAppState() => _instance;
  MockAppState._internal() {
    _sms.ensurePermission(); // ask up front so SMS works when an emergency happens
    initBackendSync();
  }

  final EmergencySmsService _sms = EmergencySmsService();

  // Direct SMS recipients (caregivers + emergency contacts). Refreshed from the backend
  // after login; the profile's emergency contact is the offline fallback.
  late List<String> alertPhones = [elderlyProfile.emergencyContactPhone.replaceAll(" ", "")];
  DateTime? _lastEmergencySmsAt;
  static const Duration _criticalSmsCooldown = Duration(minutes: 10);

  /// Sends the emergency SMS from the patient's phone (works without internet).
  Future<void> _sendEmergencySms(String reason) async {
    _lastEmergencySmsAt = DateTime.now();
    final time = TimeOfDay.fromDateTime(DateTime.now());
    final hh = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final mm = time.minute.toString().padLeft(2, "0");
    final period = time.period == DayPeriod.am ? "AM" : "PM";
    final message = "ElderGuard EMERGENCY: ${elderlyProfile.name} - $reason at $hh:$mm $period. "
        "Last vitals: HR ${heartRate.value} ${heartRate.unit}, SpO2 ${spO2.value}%, Temp ${temperature.value}°C. "
        "Please check on them immediately.";
    final sent = await _sms.sendToAll(alertPhones, message);
    debugPrint("Emergency SMS sent to $sent contact(s): $reason");
  }

  // Hard critical limits mirrored from the backend (core/constants.py) so the phone can
  // alert even when the backend is unreachable. Warning bands match each vital's normal range.
  MetricStatus _heartRateStatus(double bpm) {
    if (bpm < 40 || bpm > 130) return MetricStatus.critical;
    return bpm < 60 || bpm > 100 ? MetricStatus.warning : MetricStatus.normal;
  }

  MetricStatus _spo2Status(double percent) {
    if (percent < 90) return MetricStatus.critical;
    return percent < 95 ? MetricStatus.warning : MetricStatus.optimal;
  }

  MetricStatus _temperatureStatus(double celsius) {
    if (celsius < 35 || celsius >= 39) return MetricStatus.critical;
    return celsius < 36.1 || celsius > 37.2 ? MetricStatus.warning : MetricStatus.optimal;
  }

  bool _isLocallyCritical(WearablePacket p) =>
      (p.heartRate != null && _heartRateStatus(p.heartRate!) == MetricStatus.critical) ||
      (p.spo2 != null && _spo2Status(p.spo2!) == MetricStatus.critical) ||
      (p.temperature != null && _temperatureStatus(p.temperature!) == MetricStatus.critical);

  final ElderGuardApiService _apiService = ElderGuardApiService();

  AppUserRole currentRole = AppUserRole.elderly;
  bool isServerReachable = false;
  bool isBackendConnected = false; // signed in and the server accepted the account
  bool isLoading = false;
  String? _hospitalUrl;
  Future<String?>? _pendingQr;

  void _clearHospitalLink() {
    _hospitalUrl = null;
    _pendingQr = null;
  }
  String? _caregiverElderlyId; // linked patient a signed-in caregiver is viewing

  void setRole(AppUserRole role) {
    currentRole = role;
    notifyListeners();
  }

  // Relaying wearable data, pairing and alert contacts need the patient's own account
  bool get _isPatientSession => isBackendConnected && !AuthSession.isCaregiver;

  // Connect with the saved account (if any) and load its data; demo data stays otherwise
  Future<void> initBackendSync() async {
    try {
      isServerReachable = await _apiService.isReachable();
      if (!isServerReachable || !AuthSession.isSignedIn) {
        notifyListeners();
        return;
      }
      _apiService.useToken(AuthSession.token);
      final me = await _apiService.getMe();
      if (me.data == null) {
        if (me.unauthorized) await AuthSession.clear(); // expired token or deleted account: sign in again
        notifyListeners();
        return;
      }
      if (!isBackendConnected) _resetSchedule();
      isBackendConnected = true;
      notifyListeners();

      if (AuthSession.isCaregiver) {
        await _syncCaregiver(me.data!);
        await syncDataFromBackend();
        return;
      }
      await _syncElderlyProfile();
      await syncDataFromBackend();
      final phones = await _apiService.getAlertContactPhones();
      if (phones != null && phones.isNotEmpty) alertPhones = phones;
      if (pairedWearableId != null) {
        // Paired while offline: register it now so its packets are accepted
        await _apiService.pairDevice(name: wearableName, deviceId: pairedWearableId!, battery: wearableBattery);
      } else {
        await _restorePairedWearable();
      }
    } catch (e) {
      debugPrint("Live backend offline. Falling back to local clinical mock state: $e");
    }
  }

  /// Point the app at another backend (e.g. the demo laptop) and connect again.
  /// Returns false when the address is invalid or the server cannot be reached.
  Future<bool> setServerAddress(String address) async {
    final url = ApiConfig.normalizeServerAddress(address);
    if (url == null) return false;
    await ApiConfig.saveServer(url);
    isBackendConnected = false;
    _clearHospitalLink();
    _resetSchedule(demo: !AuthSession.isSignedIn);
    notifyListeners();
    await initBackendSync();
    return isServerReachable;
  }

  /// Returns null on success, otherwise the reason to show the user.
  Future<String?> signIn(String username, String password) async {
    final result = await _apiService.login(username, password);
    if (result.data == null) return result.error;
    await _startSession(result.data!);
    return null;
  }

  /// Returns the new account's family linking code, or the reason registration failed.
  Future<({String? linkingCode, String? error})> registerElderly(ElderlyRegistrationDraft draft) async {
    final result = await _apiService.registerElderly(draft.toJson());
    if (result.data == null) return (linkingCode: null, error: result.error);
    await _startSession(result.data!);
    return (linkingCode: result.data!["linking_code"] as String?, error: null);
  }

  /// Returns null on success, otherwise the reason to show the user.
  Future<String?> registerCaregiver(Map<String, dynamic> body) async {
    final result = await _apiService.registerCaregiver(body);
    if (result.data == null) return result.error;
    await _startSession(result.data!);
    return null;
  }

  Future<void> _startSession(Map<String, dynamic> tokenResponse) async {
    _clearHospitalLink();
    _resetSchedule();
    _caregiverElderlyId = null;
    await AuthSession.save(tokenResponse);
    currentRole = AuthSession.isCaregiver ? AppUserRole.caregiver : AppUserRole.elderly;
    await initBackendSync();
  }

  Future<void> signOut() async {
    _resetSchedule(demo: true);
    await AuthSession.clear();
    _apiService.useToken(null);
    await _ble.disconnect();
    pairedWearableId = null;
    isBackendConnected = false;
    _clearHospitalLink();
    _caregiverElderlyId = null;
    elderlyProfile = _demoElderlyProfile;
    caregiverProfile = _demoCaregiverProfile;
    alertPhones = [elderlyProfile.emergencyContactPhone.replaceAll(" ", "")];
    notifyListeners();
  }

  Future<void> _syncElderlyProfile() async {
    final p = await _apiService.getMyProfile();
    if (p == null) return;
    final contacts = (p["emergency_contacts"] as List?) ?? [];
    final contact = contacts.isNotEmpty ? contacts.first as Map<String, dynamic> : null;
    elderlyProfile = ElderlyProfile(
      id: p["id"],
      name: p["name"],
      age: p["age"],
      gender: p["gender"],
      bloodGroup: p["blood_group"],
      address: p["address"],
      phone: p["phone"],
      linkingCode: p["linking_code"],
      chronicConditions: List<String>.from(p["chronic_conditions"] ?? const []),
      allergies: List<String>.from(p["allergies"] ?? const []),
      primaryDoctor: p["primary_doctor"] ?? "",
      emergencyContactName: contact?["name"] ?? "",
      emergencyContactPhone: contact?["phone"] ?? "",
      emergencyContactRelation: contact?["relationship"] ?? "",
      avatarAsset: _demoElderlyProfile.avatarAsset,
    );
    notifyListeners();
  }

  // The caregiver portal exposes each linked patient's name, age and code; other profile
  // details are not shared with caregivers by the backend and keep their current values.
  Future<void> _syncCaregiver(Map<String, dynamic> me) async {
    final portal = await _apiService.getCaregiverPortal();
    final elders = (portal?["linked_elders"] as List?) ?? const [];
    caregiverProfile = CaregiverProfileData(
      id: me["id"],
      name: me["full_name"],
      relation: portal?["relationship"] ?? caregiverProfile.relation,
      email: me["email"] ?? "",
      phone: me["phone"],
      avatarAsset: _demoCaregiverProfile.avatarAsset,
      linkedElderlyCodes: [for (final e in elders) e["linking_code"] as String],
    );
    if (elders.isNotEmpty) {
      final first = elders.first as Map<String, dynamic>;
      _caregiverElderlyId = first["id"];
      final p = elderlyProfile;
      elderlyProfile = ElderlyProfile(
        id: first["id"],
        name: first["name"],
        age: first["age"],
        gender: p.gender,
        bloodGroup: p.bloodGroup,
        address: p.address,
        phone: p.phone,
        linkingCode: first["linking_code"],
        chronicConditions: p.chronicConditions,
        allergies: p.allergies,
        primaryDoctor: p.primaryDoctor,
        emergencyContactName: p.emergencyContactName,
        emergencyContactPhone: p.emergencyContactPhone,
        emergencyContactRelation: p.emergencyContactRelation,
        avatarAsset: p.avatarAsset,
      );
    }
    notifyListeners();
  }

  Future<void> syncDataFromBackend() async {
    try {
      final version = ++_scheduleVersion;
      // 1. Sync vitals
      final vitalsMap = await _apiService.getLatestVitals(elderlyId: _caregiverElderlyId);
      if (vitalsMap != null) {
        if (vitalsMap.containsKey("heartRate")) heartRate = vitalsMap["heartRate"]!;
        if (vitalsMap.containsKey("spO2")) spO2 = vitalsMap["spO2"]!;
        if (vitalsMap.containsKey("temperature")) temperature = vitalsMap["temperature"]!;
      }

      // 2. Sync medications
      final liveMeds = await _apiService.getMedications(elderlyId: _caregiverElderlyId);
      // An empty schedule clears prior doses. Null means the request failed.
      if (version == _scheduleVersion && liveMeds != null) {
        medications = liveMeds;
      }

      notifyListeners();
    } catch (e) {
      debugPrint("Sync error: $e");
    }
  }

  // Wearable Device State
  bool isWearableConnected = true;
  int wearableBattery = 92;
  String wearableName = "ElderGuard Band V2 #8492";

  String? pairedWearableId;
  final WearableBleService _ble = WearableBleService();
  StreamSubscription<WearablePacket>? _packetSub;
  StreamSubscription<bool>? _connectionSub;

  void setWearableConnection(bool connected) {
    isWearableConnected = connected;
    notifyListeners();
  }

  /// Connect to a scanned ESP32 and register it with the backend when reachable (FR-05, FR-07).
  /// Pairing succeeds on the Bluetooth connection alone, so the wearable works offline.
  Future<bool> pairWearable(String deviceId, String name) async {
    try {
      await _ble.connect(deviceId);
      pairedWearableId = deviceId;
      wearableName = name;
      // Register before relaying packets, otherwise the backend rejects them as "not paired"
      if (_isPatientSession) {
        await _apiService.pairDevice(name: name, deviceId: deviceId, battery: wearableBattery);
      }
      _listenToWearable();
      isWearableConnected = true;
      notifyListeners();
      unawaited(_ble.requestSync()); // the connect-time packets were sent before we were listening
      return true;
    } catch (e) {
      debugPrint("Wearable pairing failed: $e");
      return false;
    }
  }

  Future<void> reconnectWearable() async {
    if (!WearableBleService.isSupported || pairedWearableId == null) return;
    try {
      await _ble.connect(pairedWearableId!);
      _listenToWearable();
    } catch (e) {
      debugPrint("Wearable reconnect failed: $e");
    }
  }

  // Re-connect to the wearable stored on the backend after an app restart.
  Future<void> _restorePairedWearable() async {
    final device = await _apiService.getMyDevice();
    if (device == null) return;
    wearableName = device["device_name"] ?? wearableName;
    wearableBattery = device["battery_level"] ?? wearableBattery;
    final id = device["mac_address"] as String?;
    if (id != null && device["is_simulated"] != true) {
      pairedWearableId = id;
      await reconnectWearable();
    }
    notifyListeners();
  }

  void _listenToWearable() {
    _packetSub ??= _ble.packets.listen(_onWearablePacket);
    _connectionSub ??= _ble.connectionChanges.listen((connected) {
      isWearableConnected = connected;
      notifyListeners();
      if (_isPatientSession) _apiService.updateDeviceStatus(connected, battery: wearableBattery);
    });
  }

  Future<void> _onWearablePacket(WearablePacket packet) async {
    final deviceId = pairedWearableId ?? _ble.deviceId;
    if (deviceId == null) return;
    if (packet.battery != null) wearableBattery = packet.battery!;
    _showPacketVitals(packet);

    // Offline, skip the network so a fall countdown isn't delayed by request timeouts.
    final result = _isPatientSession ? await _apiService.sendTelemetry(packet.toTelemetryJson(deviceId)) : null;
    if (packet.isFall) {
      activeFallIncidentId = result?["incident_id"] as String?;
      _openFallCountdown();
    }
    if (_isPatientSession) await syncDataFromBackend();

    // Critical vitals: backend verdict, or local hard limits when offline. Rate-limited so a
    // persisting condition (or an SOS/fall that was just texted) doesn't flood caregivers.
    final critical = result?["risk_level"] == "critical" || _isLocallyCritical(packet);
    final recentlyAlerted = _lastEmergencySmsAt != null &&
        DateTime.now().difference(_lastEmergencySmsAt!) < _criticalSmsCooldown;
    if (critical && !packet.isFall && !recentlyAlerted) {
      await _sendEmergencySms("CRITICAL health readings detected by the wearable");
    }
  }

  // Show the wearable's readings straight away. A field missing from the packet means that
  // sensor has no valid reading right now, so it must not keep showing an older number.
  void _showPacketVitals(WearablePacket p) {
    heartRate = _liveVital(heartRate, p.heartRate, 0, _heartRateStatus);
    spO2 = _liveVital(spO2, p.spo2, 0, _spo2Status);
    temperature = _liveVital(temperature, p.temperature, 1, _temperatureStatus);
    notifyListeners();
  }

  VitalReading _liveVital(VitalReading vital, double? reading, int decimals, MetricStatus Function(double) statusOf) {
    if (reading == null) {
      return vital.copyWith(value: "--", statusText: "No reading", status: MetricStatus.normal);
    }
    final status = statusOf(reading);
    final text = switch (status) {
      MetricStatus.critical => "Critical",
      MetricStatus.warning => "Needs Attention",
      MetricStatus.normal => "Normal",
      MetricStatus.optimal => "Optimal",
    };
    return vital.copyWith(value: reading.toStringAsFixed(decimals), statusText: text, status: status);
  }

  void _openFallCountdown() {
    final nav = appNavigatorKey.currentState;
    if (nav == null || FallDetectedCountdownScreen.isOpen) return;
    nav.push(MaterialPageRoute(builder: (_) => FallDetectedCountdownScreen(incidentId: activeFallIncidentId)));
  }

  // Elderly Profile (demo data until an account is signed in)
  static const ElderlyProfile _demoElderlyProfile = ElderlyProfile(
    id: "ELD-001",
    name: "Kamala Perera",
    age: 72,
    gender: "Female",
    bloodGroup: "O+",
    address: "No. 42, Temple Road, Colombo 03",
    phone: "+94 77 123 4567",
    linkingCode: "EG-8829-KP",
    chronicConditions: ["Hypertension", "Type 2 Diabetes", "Mild Arthritis"],
    allergies: ["Penicillin", "Sulfa Drugs"],
    primaryDoctor: "Dr. Anura Wijesinghe (General Hospital)",
    emergencyContactName: "Nimal Perera",
    emergencyContactPhone: "+94 71 987 6543",
    emergencyContactRelation: "Son",
    avatarAsset: AppAssets.avatarKamala,
  );
  ElderlyProfile elderlyProfile = _demoElderlyProfile;

  // Caregiver Profile
  static const CaregiverProfileData _demoCaregiverProfile = CaregiverProfileData(
    id: "CG-001",
    name: "Nimal Perera",
    relation: "Son & Primary Caregiver",
    email: "nimal.perera@gmail.com",
    phone: "+94 71 987 6543",
    avatarAsset: AppAssets.avatarNimal,
    linkedElderlyCodes: ["EG-8829-KP"],
  );
  CaregiverProfileData caregiverProfile = _demoCaregiverProfile;

  // Vitals
  VitalReading heartRate = const VitalReading(
    label: "Heart Rate",
    value: "74",
    unit: "BPM",
    statusText: "Normal & Regular",
    status: MetricStatus.normal,
    icon: Icons.favorite_rounded,
    tintColor: Color(0xFFE53935),
    normalRange: "60 - 100 BPM",
    history7Days: [72, 75, 78, 71, 74, 76, 74],
  );

  VitalReading spO2 = const VitalReading(
    label: "Blood Oxygen",
    value: "98",
    unit: "%",
    statusText: "Optimal Saturation",
    status: MetricStatus.optimal,
    icon: Icons.air_rounded,
    tintColor: Color(0xFF00838F),
    normalRange: "95% - 100%",
    history7Days: [98, 97, 98, 99, 98, 98, 98],
  );

  VitalReading temperature = const VitalReading(
    label: "Body Temp",
    value: "36.6",
    unit: "°C",
    statusText: "Healthy Range",
    status: MetricStatus.optimal,
    icon: Icons.thermostat_rounded,
    tintColor: Color(0xFFF59E0B),
    normalRange: "36.1°C - 37.2°C",
    history7Days: [36.5, 36.6, 36.7, 36.6, 36.4, 36.6, 36.6],
  );

  // Medications
  int _scheduleVersion = 0;
  List<MedicationItem> medications = AuthSession.isSignedIn ? [] : _sampleSchedule();

  void _resetSchedule({bool demo = false}) {
    _scheduleVersion++;
    medications = demo ? _sampleSchedule() : [];
  }

  static List<MedicationItem> _sampleSchedule() => [
    MedicationItem(
      id: "MED-1",
      name: "Metformin 500mg",
      dosage: "1 Tablet",
      time: "08:00 AM",
      schedulePeriod: "Morning",
      instruction: "After Breakfast",
      isTaken: true,
    ),
    MedicationItem(
      id: "MED-2",
      name: "Amlodipine 5mg",
      dosage: "1 Tablet",
      time: "08:30 AM",
      schedulePeriod: "Morning",
      instruction: "With Water",
      isTaken: true,
    ),
    MedicationItem(
      id: "MED-3",
      name: "Calcium & Vit D3",
      dosage: "1 Capsule",
      time: "01:00 PM",
      schedulePeriod: "Afternoon",
      instruction: "After Lunch",
      isTaken: false,
    ),
    MedicationItem(
      id: "MED-4",
      name: "Atorvastatin 10mg",
      dosage: "1 Tablet",
      time: "08:30 PM",
      schedulePeriod: "Evening",
      instruction: "Before Sleep",
      isTaken: false,
    ),
  ];

  /// Keep the displayed dose unchanged until the server acknowledges the write.
  Future<bool> toggleMedication(String id) async {
    final index = medications.indexWhere((m) => m.id == id);
    if (index == -1) return false;
    final dose = medications[index];
    final next = !dose.isTaken;
    if (AuthSession.isSignedIn) {
      if (!isBackendConnected || !await _apiService.confirmDose(id, next)) return false;
      if (!medications.contains(dose)) return false;
      _scheduleVersion++;
    }
    dose.isTaken = next;
    notifyListeners();
    return true;
  }

  // Emergency Events
  List<EmergencyEvent> emergencyEvents = [
    EmergencyEvent(
      id: "EVT-101",
      title: "Potential Fall Detected",
      description: "Sudden deceleration 2.8G registered by wearable in Living Room.",
      timestamp: DateTime.now().subtract(const Duration(minutes: 42)),
      severity: EventSeverity.critical,
      location: "Living Room (Ground Floor)",
      impactForceG: 2.8,
      resolved: true,
    ),
    EmergencyEvent(
      id: "EVT-102",
      title: "Elevated Heart Rate",
      description: "Pulse reached 108 BPM while resting.",
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      severity: EventSeverity.warning,
      location: "Bedroom",
      impactForceG: null,
      resolved: true,
    ),
    EmergencyEvent(
      id: "EVT-103",
      title: "Wearable Recharged",
      description: "Battery reached 95% and reconnected to monitoring hub.",
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      severity: EventSeverity.info,
      location: "Charging Cradle",
      impactForceG: null,
      resolved: true,
    ),
  ];

  String? activeFallIncidentId;

  /// Called when the countdown screen opens. Wearable falls already have an incident;
  /// the manual demo button records one here.
  Future<void> beginFallCountdown(String? incidentId) async {
    if (incidentId != null) {
      activeFallIncidentId = incidentId;
      return;
    }
    await triggerFall(2.8, "Living Room");
  }

  /// Countdown expired or user pressed "send now": alert caregivers (FR-14, FR-21).
  Future<void> escalateActiveFall() async {
    final id = activeFallIncidentId;
    await Future.wait([
      _sendEmergencySms("a FALL was detected and they did not respond"),
      if (id != null) _apiService.escalateEmergency(id),
    ]);
  }

  Future<void> cancelActiveFall() async {
    final id = activeFallIncidentId;
    activeFallIncidentId = null;
    if (id != null) await cancelAlarm(id);
  }

  Future<void> triggerSos() async {
    // SMS first (no internet needed), backend push in parallel
    final smsFuture = _sendEmergencySms("SOS button pressed - they need help");
    final res = await _apiService.triggerSos();
    await smsFuture;
    if (res != null) {
      emergencyEvents.insert(
        0,
        EmergencyEvent(
          id: res["id"] ?? "EVT-${DateTime.now().millisecondsSinceEpoch}",
          title: res["title"] ?? "Manual SOS Triggered",
          description: res["description"] ?? "Emergency help requested.",
          timestamp: DateTime.now(),
          severity: EventSeverity.critical,
          location: res["location_text"] ?? "Home",
          impactForceG: null,
          resolved: false,
        ),
      );
      notifyListeners();
    }
  }

  /// The server revokes the previous link when creating a replacement.
  /// Share an in-flight request and ignore replies from a previous session.
  Future<String?> ensureHospitalQrUrl({bool refresh = false}) async {
    if (!_isPatientSession || !AuthSession.isSignedIn) return null;
    if (!refresh && _hospitalUrl != null) return _hospitalUrl;
    _hospitalUrl = null;
    final request = _pendingQr ??= _apiService.generateHospitalQRToken();
    final url = await request;
    if (identical(request, _pendingQr)) {
      _pendingQr = null;
      _hospitalUrl = url;
    }
    return _hospitalUrl;
  }

  Future<void> triggerFall(double gForce, String location) async {
    try {
      final res = await _apiService.reportFall(impactG: gForce, location: location);
      if (res != null) {
        activeFallIncidentId = res["id"] as String?;
        emergencyEvents.insert(
          0,
          EmergencyEvent(
            id: res["id"] ?? "EVT-${DateTime.now().millisecondsSinceEpoch}",
            title: res["title"] ?? "Potential Fall Detected",
            description: res["description"] ?? "Deceleration registered.",
            timestamp: DateTime.now(),
            severity: EventSeverity.critical,
            location: location,
            impactForceG: gForce,
            resolved: false,
          ),
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Trigger fall error: $e");
    }
  }

  Future<void> cancelAlarm(String eventId) async {
    try {
      await _apiService.cancelEmergency(eventId);
      final idx = emergencyEvents.indexWhere((e) => e.id == eventId);
      if (idx != -1) {
        emergencyEvents[idx] = EmergencyEvent(
          id: emergencyEvents[idx].id,
          title: emergencyEvents[idx].title,
          description: "${emergencyEvents[idx].description} (False alarm canceled)",
          timestamp: emergencyEvents[idx].timestamp,
          severity: EventSeverity.info,
          location: emergencyEvents[idx].location,
          impactForceG: emergencyEvents[idx].impactForceG,
          resolved: true,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Cancel alarm error: $e");
    }
  }
}
