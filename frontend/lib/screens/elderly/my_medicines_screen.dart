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
      builder: (context, _) => DailyMedicines(doses: state.medications, onToggle: state.toggleMedication),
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
    if (_saving.contains(id)) return;
    setState(() {
      _saving.add(id);
    });
    final saved = await widget.onToggle(id);
    if (!mounted) return;
    setState(() {
      _saving.remove(id);
    });
    if (!saved) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Dose change was not saved. Please retry.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final taken = widget.doses.where((dose) => dose.isTaken).length;
    final visible = widget.doses.where((dose) {
      if (_activeTab == 'Taken') return dose.isTaken;
      if (_activeTab == 'Not taken') return !dose.isTaken;
      return true;
    }).toList();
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
            tooltip: "Preview sample adherence report",
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const MedicationAdherenceScreen()));
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                "Today: $taken of ${widget.doses.length} doses marked taken",
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final tab in ['Today', 'Not taken', 'Taken'])
                  ChoiceChip(
                    label: Text(tab),
                    selected: _activeTab == tab,
                    onSelected: (_) => setState(() => _activeTab = tab),
                  ),
              ],
            ),
            if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  widget.doses.isEmpty ? 'No doses to display today.' : 'No doses match this filter.',
                ),
              ),

            // Medications List
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                itemCount: visible.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final med = visible[index];
                  return ClinicalCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: med.isTaken ? AppColors.successSoftBg : AppColors.primaryLight,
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
                                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: _saving.contains(med.id) ? null : () => _toggle(med.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: med.isTaken ? AppColors.successSoftBg : AppColors.primary,
                            foregroundColor: med.isTaken ? AppColors.successGreen : Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(med.isTaken ? Icons.check_circle_rounded : Icons.alarm_rounded, size: 16),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  _saving.contains(med.id)
                                      ? "Saving…"
                                      : med.isTaken
                                      ? "Taken"
                                      : "Mark taken",
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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
