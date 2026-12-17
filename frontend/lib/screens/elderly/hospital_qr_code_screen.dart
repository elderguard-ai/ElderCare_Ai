import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/common/clinical_card.dart';
import '../../state/mock_app_state.dart';

class HospitalQrCodeScreen extends StatelessWidget {
  const HospitalQrCodeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = MockAppState();
    final profile = state.elderlyProfile;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Hospital Emergency QR"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            children: [
              Text(
                "Emergency Triage Access",
                style: AppTypography.headlineSm.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textNavy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Paramedics and hospital doctors can scan this code to immediately review allergies and medical records.",
                textAlign: TextAlign.center,
                style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 24),

              // QR Code Card
              ClinicalCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Patient Header
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primaryLight,
                          ),
                          child: const Icon(Icons.local_hospital_rounded, color: AppColors.primary, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textNavy,
                                ),
                              ),
                              Text(
                                "Blood Group: ${profile.bloodGroup} • Age ${profile.age}",
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.emergencyRed,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 28, color: AppColors.borderLight),

                    HospitalQrPanel(load: state.ensureHospitalQrUrl),
                    const SizedBox(height: 20),

                    if (profile.allergies.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.emergencySoftBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFFCDD2)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: AppColors.emergencyRed, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "Allergies: ${profile.allergies.join(', ')}",
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.emergencyRedDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Only a server-generated URL may be encoded. No profile data is embedded.
class HospitalQrPanel extends StatefulWidget {
  const HospitalQrPanel({super.key, required this.load});
  final Future<String?> Function({required bool refresh}) load;

  @override
  State<HospitalQrPanel> createState() => _HospitalQrPanelState();
}

class _HospitalQrPanelState extends State<HospitalQrPanel> {
  late Future<String?> _request;

  @override
  void initState() {
    super.initState();
    _request = widget.load(refresh: false);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _request,
      builder: (context, snapshot) {
        final waiting = snapshot.connectionState != ConnectionState.done;
        final url = snapshot.data;
        return Column(
          children: [
            if (waiting)
              const CircularProgressIndicator(semanticsLabel: 'Getting hospital QR code')
            else if (url == null)
              const Text(
                'QR unavailable. Check your connection and sign in as the patient.',
                textAlign: TextAlign.center,
              )
            else
              Semantics(
                label: 'Hospital summary QR code',
                image: true,
                excludeSemantics: true,
                child: QrImageView(data: url, size: 210, backgroundColor: Colors.white),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: waiting
                  ? null
                  : () {
                      final next = widget.load(refresh: true);
                      setState(() {
                        _request = next;
                      });
                    },
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(!waiting && url == null ? 'Try again' : 'Refresh QR Code'),
            ),
            const Text('Refreshing replaces the previous link.', textAlign: TextAlign.center),
          ],
        );
      },
    );
  }
}
