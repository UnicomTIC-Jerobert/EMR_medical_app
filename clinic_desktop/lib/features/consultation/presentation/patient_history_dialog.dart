// lib/features/consultation/presentation/patient_history_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../patients/models/patient.dart';
import '../data/visit_repository.dart';
import 'prescription_pdf_dialog.dart';

class PatientHistoryDialog extends ConsumerStatefulWidget {
  final Patient patient;

  const PatientHistoryDialog({super.key, required this.patient});

  @override
  ConsumerState<PatientHistoryDialog> createState() =>
      _PatientHistoryDialogState();
}

class _PatientHistoryDialogState extends ConsumerState<PatientHistoryDialog> {
  List<VisitRecord> _visits = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final history = await ref
        .read(visitRepositoryProvider)
        .getPatientVisits(widget.patient.id);
    if (mounted) {
      setState(() {
        _visits = history;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.bgSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const FaIcon(FontAwesomeIcons.clockRotateLeft,
                          size: 18, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Consultation History: ${widget.patient.fullName}",
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            "Patient ID: ${widget.patient.id} • Mobile: ${widget.patient.mobile} • DOB: ${widget.patient.dob}",
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 24, color: AppColors.border),

              // Content Body
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : _visits.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                FaIcon(FontAwesomeIcons.folderOpen,
                                    size: 36, color: Colors.grey.shade300),
                                const SizedBox(height: 12),
                                const Text(
                                  "No previous consultation records found for this patient.",
                                  style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 13.5),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            itemCount: _visits.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, index) {
                              final visit = _visits[index];
                              final dateFormatted =
                                  DateFormat('dd MMM yyyy, hh:mm a')
                                      .format(visit.visitDate);

                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  border: Border.all(color: AppColors.border),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Visit Header Bar
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(Icons.event_note,
                                                size: 16,
                                                color: AppColors.primary),
                                            const SizedBox(width: 8),
                                            Text(
                                              dateFormatted,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13.5),
                                            ),
                                            const SizedBox(width: 12),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                border: Border.all(
                                                    color: AppColors.border),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(visit.id,
                                                  style: const TextStyle(
                                                      fontSize: 11,
                                                      color:
                                                          AppColors.textMuted)),
                                            ),
                                          ],
                                        ),
                                        OutlinedButton.icon(
                                          icon:
                                              const Icon(Icons.print, size: 14),
                                          label: const Text("Reprint Rx"),
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            textStyle:
                                                const TextStyle(fontSize: 11.5),
                                          ),
                                          onPressed: () {
                                            showDialog(
                                              context: context,
                                              builder: (_) =>
                                                  PrescriptionPdfDialog(
                                                patient: widget.patient,
                                                clinicalData:
                                                    visit.clinicalData,
                                                complaints:
                                                    visit.chiefComplaints,
                                                items: visit.prescriptions,
                                                visitRef: visit.id,
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 10),

                                    // Vitals Strip
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                            color: const Color(0xFFE2E8F0)),
                                      ),
                                      child: Wrap(
                                        spacing: 16,
                                        children: [
                                          _vitalText("BP",
                                              visit.clinicalData.bp, "mmHg"),
                                          _vitalText("Pulse",
                                              visit.clinicalData.pulse, "bpm"),
                                          _vitalText(
                                              "Temp",
                                              visit.clinicalData.temperature,
                                              "°F"),
                                          _vitalText("Weight",
                                              visit.clinicalData.weight, "kg"),
                                          _vitalText("SpO2",
                                              visit.clinicalData.spo2, "%"),
                                        ],
                                      ),
                                    ),

                                    if (visit.chiefComplaints.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text.rich(
                                        TextSpan(
                                          text: "Clinical Notes: ",
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12.5),
                                          children: [
                                            TextSpan(
                                              text: visit.chiefComplaints,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.normal,
                                                  color: AppColors.textMuted),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],

                                    const SizedBox(height: 10),

                                    // Prescribed Medicines Table
                                    const Text("Prescribed Medicines:",
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12)),
                                    const SizedBox(height: 4),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        border: Border.all(
                                            color: const Color(0xFFE2E8F0)),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Column(
                                        children:
                                            visit.prescriptions.map((med) {
                                          final isOutside =
                                              med.medicineId <= 0 ||
                                                  med.medicineName
                                                      .contains('(Outside)');
                                          final displayName = med.medicineName
                                              .replaceAll(' (Outside)', '');

                                          return Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 6),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  flex: 3,
                                                  child: Row(
                                                    children: [
                                                      Flexible(
                                                        child: Text(
                                                          displayName,
                                                          style:
                                                              const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  fontSize: 12),
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ),
                                                      if (isOutside) ...[
                                                        const SizedBox(
                                                            width: 6),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal: 5,
                                                                  vertical: 1),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: const Color(
                                                                0xFFF3E8FF),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        3),
                                                            border: Border.all(
                                                                color: const Color(
                                                                    0xFFE9D5FF)),
                                                          ),
                                                          child: const Text(
                                                            "Outside Rx",
                                                            style: TextStyle(
                                                                fontSize: 9,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color: Color(
                                                                    0xFF7E22CE)),
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                                Expanded(
                                                  flex: 2,
                                                  child: Text(med.dosage,
                                                      style: const TextStyle(
                                                          fontSize: 11.5,
                                                          color: AppColors
                                                              .textMuted)),
                                                ),
                                                Expanded(
                                                  flex: 2,
                                                  child: Text(med.frequency,
                                                      style: const TextStyle(
                                                          fontSize: 11.5)),
                                                ),
                                                Expanded(
                                                  flex: 2,
                                                  child: Text(
                                                      "${med.durationDays} days",
                                                      style: const TextStyle(
                                                          fontSize: 11.5)),
                                                ),
                                                Expanded(
                                                  flex: 3,
                                                  child: Text(med.instructions,
                                                      style: const TextStyle(
                                                          fontSize: 11.5,
                                                          color: AppColors
                                                              .textMuted)),
                                                ),
                                              ],
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
              ),

              const SizedBox(height: 14),

              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text("Close"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _vitalText(String label, String value, String unit) {
    if (value.isEmpty) return const SizedBox();
    return Text(
      "$label: $value $unit",
      style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF334155)),
    );
  }
}
