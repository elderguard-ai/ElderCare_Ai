import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/common/clinical_card.dart';
import '../../state/mock_app_state.dart';
import '../../models/medication.dart';
import 'medication_adherence_screen.dart';

class MyMedicinesScreen extends StatelessWidget {
  const MyMedicinesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = MockAppState();
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => DailyMedicines(
        doses: state.medications,
        onToggle: state.toggleMedication,
      ),
    );
  }
}

class DailyMedicines extends StatefulWidget {
  final List<MedicationItem> doses;
  final Future<bool> Function(String id) onToggle;

  const DailyMedicines({super.key, required this.doses, required this.onToggle});

  @override
  State<DailyMedicines> createState() => _DailyMedicinesState();
}

class _DailyMedicinesState extends State<DailyMedicines> {
  String _activeTab = "Today";
  final _saving = <String>{};

  Future<void> _toggle(String id) async {
    if (!_saving.add(id)) return;
    setState(() {});
    final saved = await widget.onToggle(id);
    if (!mounted) return;
    setState(() { _saving.remove(id); });
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dose change was not saved. Please retry.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("My Medicines"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.insights_rounded, color: AppColors.primary),
            tooltip: "Adherence Score",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MedicationAdherenceScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Adherence Score Banner Card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: ClinicalCard(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MedicationAdherenceScreen()),
                  );
                },
                backgroundColor: const Color(0xFFF0FDF4),
                borderColor: const Color(0xFFBBF7D0),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text(
                          "94%",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.successGreen,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "7-Day Adherence Streak",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textNavy,
                            ),
                          ),
                          Text(
                            "Excellent work! All critical morning doses taken.",
                            style: TextStyle(fontSize: 12, color: Color(0xFF166534)),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.successGreen),
                  ],
                ),
              ),
            ),

            // Tab Filter Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: ["Today", "Upcoming", "History"].map((tab) {
                  final isSelected = _activeTab == tab;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Center(child: Text(tab)),
                        selected: isSelected,
                        onSelected: (_) => setState(() => _activeTab = tab),
                        selectedColor: AppColors.primary,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? Colors.white : AppColors.textDark,
                        ),
                        side: BorderSide(
                          color: isSelected ? AppColors.primary : AppColors.borderLight,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Medications List
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                itemCount: widget.doses.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final med = widget.doses[index];
                  return ClinicalCard(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: med.isTaken
                                ? AppColors.successSoftBg
                                : AppColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.medication_rounded,
                            color: med.isTaken ? AppColors.successGreen : AppColors.primary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                children: [
                                  Text(
                                    med.schedulePeriod,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text("•", style: TextStyle(color: AppColors.textMuted)),
                                  const SizedBox(width: 6),
                                  Text(
                                    med.time,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                med.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textNavy,
                                ),
                              ),
                              Text(
                                "${med.dosage} • ${med.instruction}",
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Action Toggle Button
                        ElevatedButton(
                          onPressed: _saving.contains(med.id) ? null : () => _toggle(med.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: med.isTaken
                                ? AppColors.successSoftBg
                                : AppColors.primary,
                            foregroundColor: med.isTaken
                                ? AppColors.successGreen
                                : Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                med.isTaken
                                    ? Icons.check_circle_rounded
                                    : Icons.alarm_rounded,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _saving.contains(med.id) ? "Saving…" : med.isTaken ? "Taken" : "Mark taken",
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
