// lib/features/queue/presentation/pharmacy_counter_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../consultation/presentation/prescription_pdf_dialog.dart';
import '../../consultation/models/visit_models.dart';
import '../../patients/data/patient_repository.dart';
import '../data/queue_repository.dart';
import 'queue_providers.dart';

class PharmacyCounterView extends ConsumerWidget {
  const PharmacyCounterView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queueAsync = ref.watch(todayQueueProvider);

    return queueAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text("Error: $e")),
      data: (items) {
        final pendingList = items.where((i) => i.isPharmacyPending).toList();
        final completedList = items.where((i) => i.isCompleted).toList();

        return ListView(
          children: [
            // Status Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 4,
                      offset: Offset(0, 2))
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const FaIcon(FontAwesomeIcons.prescriptionBottleMedical,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                              "Pharmacy Collection & Medicine Dispensing Counter",
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          Text(
                              "${pendingList.length} patient(s) ready for medicine pickup and billing",
                              style: const TextStyle(
                                  fontSize: 12.5, color: AppColors.textMuted)),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(6)),
                    child: Text("${completedList.length} Dispensed Today",
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                  ),
                ],
              ),
            ),

            if (pendingList.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(60),
                decoration: BoxDecoration(
                    color: AppColors.bgSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border)),
                child: const Column(
                  children: [
                    FaIcon(FontAwesomeIcons.boxesPacking,
                        size: 40, color: AppColors.textLight),
                    SizedBox(height: 14),
                    Text("No Pending Prescriptions to Dispense",
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text(
                        "When a doctor finalizes a consultation, the prescription will appear here for medicine collection.",
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: pendingList.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final item = pendingList[index];

                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.bgSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x0A000000),
                            blurRadius: 4,
                            offset: Offset(0, 2))
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Patient & Token Banner
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                      color: const Color(0xFFF3E8FF),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                          color: const Color(0xFFE9D5FF))),
                                  child: Text("Token #${item.tokenNumber}",
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: Color(0xFF7E22CE))),
                                ),
                                const SizedBox(width: 12),
                                Text(item.patientName,
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(width: 8),
                                Text("(${item.patientGender}, ${item.age} yrs)",
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textMuted)),
                                const SizedBox(width: 12),
                                Text("Ref: ${item.visitId ?? '—'}",
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textLight)),
                              ],
                            ),

                            // Actions: [Reprint] & [Dispense & Complete]
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.print, size: 14),
                                  label: const Text("Print Prescription"),
                                  onPressed: () async {
                                    final patient = await ref
                                        .read(patientRepositoryProvider)
                                        .getPatientById(item.patientId);
                                    if (patient != null && context.mounted) {
                                      showDialog(
                                        context: context,
                                        builder: (_) => PrescriptionPdfDialog(
                                          patient: patient,
                                          clinicalData: ClinicalData(
                                              bp: '',
                                              pulse: '',
                                              temperature: '',
                                              weight: '',
                                              spo2: '',
                                              customNotes: {}),
                                          complaints: item.chiefComplaints,
                                          items: item.prescriptions,
                                          visitRef: item.visitId ?? 'VISIT',
                                        ),
                                      );
                                    }
                                  },
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  icon: const FaIcon(
                                      FontAwesomeIcons.circleCheck,
                                      size: 12),
                                  label: const Text("Dispense & Complete"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.success,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 10),
                                  ),
                                  onPressed: () async {
                                    await ref
                                        .read(queueRepositoryProvider)
                                        .completeDispensing(item.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              "Medicines dispensed to ${item.patientName}! Visit closed."),
                                          backgroundColor: AppColors.success,
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),
                        const Divider(height: 1, color: AppColors.border),
                        const SizedBox(height: 10),

                        // Prescribed Medicines List
                        const Text("Medicines to Dispense:",
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textMuted)),
                        const SizedBox(height: 6),
                        ...item.prescriptions.map((med) {
                          final isOutside = med.medicineId <= 0 ||
                              med.medicineName.contains('(Outside)');

                          return Container(
                            margin: const EdgeInsets.only(bottom: 4),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(4)),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: Row(
                                    children: [
                                      Text(med.medicineName,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13)),
                                      if (isOutside) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 1),
                                          decoration: BoxDecoration(
                                              color: const Color(0xFFF3E8FF),
                                              borderRadius:
                                                  BorderRadius.circular(3)),
                                          child: const Text("Outside Purchase",
                                              style: TextStyle(
                                                  color: Color(0xFF7E22CE),
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                Expanded(
                                    flex: 2,
                                    child: Text(med.dosage,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted))),
                                Expanded(
                                    flex: 2,
                                    child: Text(med.frequency,
                                        style: const TextStyle(fontSize: 12))),
                                Expanded(
                                    flex: 2,
                                    child: Text("${med.durationDays} days",
                                        style: const TextStyle(fontSize: 12))),
                                Expanded(
                                    flex: 3,
                                    child: Text(med.instructions,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted))),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
