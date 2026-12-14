// lib/features/queue/presentation/pharmacy_counter_view.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../consultation/presentation/prescription_pdf_dialog.dart';
import '../../consultation/models/visit_models.dart';
import '../../patients/data/patient_repository.dart';
import '../../billing/models/billing_models.dart';
import '../../billing/presentation/checkout_dialog.dart';
import '../models/queue_item.dart';
import 'queue_providers.dart';

class PharmacyCounterView extends ConsumerStatefulWidget {
  const PharmacyCounterView({super.key});

  @override
  ConsumerState<PharmacyCounterView> createState() =>
      _PharmacyCounterViewState();
}

class _PharmacyCounterViewState extends ConsumerState<PharmacyCounterView> {
  int _activeTab = 0; // 0 = Pending Dispensing, 1 = Completed Today Log
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final queueAsync = ref.watch(todayQueueProvider);

    return queueAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(40.0),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, _) => Center(child: Text("Error: $e")),
      data: (items) {
        final query = _searchController.text.trim().toLowerCase();

        // 1. Pending List (Waiting for medicine collection)
        final pendingList = items.where((i) {
          final matchesStatus = i.isPharmacyPending;
          final matchesQuery = query.isEmpty ||
              i.patientName.toLowerCase().contains(query) ||
              i.patientMobile.contains(query) ||
              i.tokenNumber.toString() == query;
          return matchesStatus && matchesQuery;
        }).toList();

        // 2. Completed List (Visits finalized & medicines dispensed today)
        final completedList = items.where((i) {
          final matchesStatus = i.isCompleted;
          final matchesQuery = query.isEmpty ||
              i.patientName.toLowerCase().contains(query) ||
              i.patientMobile.contains(query) ||
              i.tokenNumber.toString() == query;
          return matchesStatus && matchesQuery;
        }).toList();

        return ListView(
          children: [
            // Status Header Bar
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
                          const Text("Pharmacy Collection & Patient Visits Log",
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          Text(
                              "${pendingList.length} patient(s) ready for collection • ${completedList.length} visit(s) completed today",
                              style: const TextStyle(
                                  fontSize: 12.5, color: AppColors.textMuted)),
                        ],
                      ),
                    ],
                  ),

                  // Refresh Button
                  OutlinedButton.icon(
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text("Refresh List"),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      textStyle: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    onPressed: () => ref.refresh(todayQueueProvider),
                  ),
                ],
              ),
            ),

            // Controls & Tab Switcher Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Tab Switcher Pill
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      _buildTabButton(
                          0,
                          "Pending Dispensing (${items.where((i) => i.isPharmacyPending).length})",
                          FontAwesomeIcons.clock),
                      _buildTabButton(
                          1,
                          "Completed Visits Log (${items.where((i) => i.isCompleted).length})",
                          FontAwesomeIcons.circleCheck),
                    ],
                  ),
                ),

                // Search Box
                SizedBox(
                  width: 340,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: "Search by token #, patient name, mobile...",
                      prefixIcon: const Icon(Icons.search,
                          size: 18, color: AppColors.textMuted),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 16),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Conditional View Rendering
            _activeTab == 0
                ? _buildPendingView(pendingList)
                : _buildCompletedView(completedList),
          ],
        );
      },
    );
  }

  // ==========================================
  // TAB 0: PENDING DISPENSING
  // ==========================================
  Widget _buildPendingView(List<QueueItem> pendingList) {
    if (pendingList.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(60),
        decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border)),
        child: const Column(
          children: [
            FaIcon(FontAwesomeIcons.circleCheck,
                size: 40, color: AppColors.success),
            SizedBox(height: 14),
            Text("No Pending Prescriptions",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(height: 4),
            Text(
                "All patient prescriptions have been dispensed. When a doctor finalizes a consultation, it will appear here.",
                style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ],
        ),
      );
    }

    return ListView.separated(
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
                  color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Patient Banner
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
                            border: Border.all(color: const Color(0xFFE9D5FF))),
                        child: Text("Token #${item.tokenNumber}",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Color(0xFF7E22CE))),
                      ),
                      const SizedBox(width: 12),
                      Text(item.patientName,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      Text("(${item.patientGender}, ${item.age} yrs)",
                          style: const TextStyle(
                              fontSize: 12.5, color: AppColors.textMuted)),
                      const SizedBox(width: 12),
                      Text("Ref: ${item.visitId ?? '—'}",
                          style: const TextStyle(
                              fontSize: 11.5, color: AppColors.textLight)),
                    ],
                  ),

                  // Actions: [Reprint] & [Collect Payment & Dispense]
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

                      // Launches the CheckoutDialog with doctor-tagged procedures preloaded
                      ElevatedButton.icon(
                        icon: const FaIcon(FontAwesomeIcons.fileInvoiceDollar,
                            size: 13),
                        label: const Text("Collect & Dispense"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                        ),
                        onPressed: () {
                          // Extract doctor-ordered procedures from clinicalData
                          List<InvoiceItem> preloadedServices = [];
                          if (item.clinicalData.isNotEmpty) {
                            final customNotes =
                                item.clinicalData['customNotes'];
                            if (customNotes is Map &&
                                customNotes.containsKey('billable_services')) {
                              try {
                                final raw = customNotes['billable_services'];
                                final decoded = (raw is String
                                    ? jsonDecode(raw)
                                    : raw) as List;
                                preloadedServices = decoded
                                    .map((e) => InvoiceItem(
                                          serviceId: e['service_id'] as int?,
                                          serviceName:
                                              e['service_name'] as String? ??
                                                  '',
                                          unitPrice: (e['unit_price'] as num?)
                                                  ?.toDouble() ??
                                              0.0,
                                          quantity:
                                              (e['quantity'] as int?) ?? 1,
                                        ))
                                    .toList();
                              } catch (_) {}
                            }
                          }

                          showDialog(
                            context: context,
                            builder: (_) => CheckoutDialog(
                              queueItem: item,
                              preloadedServices: preloadedServices,
                            ),
                          );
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                                    fontWeight: FontWeight.w600, fontSize: 13)),
                            if (isOutside) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                    color: const Color(0xFFF3E8FF),
                                    borderRadius: BorderRadius.circular(3)),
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
                                  fontSize: 12, color: AppColors.textMuted))),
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
                                  fontSize: 12, color: AppColors.textMuted))),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  // ==========================================
  // TAB 1: COMPLETED VISITS & DISPENSED LOG
  // ==========================================
  Widget _buildCompletedView(List<QueueItem> completedList) {
    if (completedList.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(60),
        decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border)),
        child: const Column(
          children: [
            FaIcon(FontAwesomeIcons.folderOpen,
                size: 40, color: AppColors.textLight),
            SizedBox(height: 14),
            Text("No Completed Visits Today",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(height: 4),
            Text(
                "When you dispense medicines and complete a visit, the historical record will appear here.",
                style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: completedList.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = completedList[index];
        final timeFormatted = DateFormat('hh:mm a').format(item.checkInTime);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.successBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Center(
                      child: Text(
                        "#${item.tokenNumber}",
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.success),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(item.patientName,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w700)),
                          const SizedBox(width: 8),
                          Text("(${item.patientGender}, ${item.age} yrs)",
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted)),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                                color: AppColors.successBg,
                                borderRadius: BorderRadius.circular(4)),
                            child: const Text("BILLED & CLOSED",
                                style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.success)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Text("Mobile: ${item.patientMobile}",
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted)),
                          const SizedBox(width: 12),
                          Text("Arrived: $timeFormatted",
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted)),
                          const SizedBox(width: 12),
                          Text("Ref: ${item.visitId ?? '—'}",
                              style: const TextStyle(
                                  fontSize: 11.5, color: AppColors.textLight)),
                          if (item.prescriptions.isNotEmpty) ...[
                            const SizedBox(width: 12),
                            Text("${item.prescriptions.length} items dispensed",
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary)),
                          ],
                        ],
                      ),
                    ],
                  ),
                ],
              ),

              // Action: Reprint Prescription/Bill
              OutlinedButton.icon(
                icon: const Icon(Icons.print, size: 14),
                label: const Text("Reprint Rx"),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(fontSize: 12),
                ),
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
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabButton(int index, String label, IconData icon) {
    final isSelected = _activeTab == index;
    return InkWell(
      onTap: () => setState(() => _activeTab = index),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelected
              ? const [BoxShadow(color: Color(0x1A000000), blurRadius: 3)]
              : null,
        ),
        child: Row(
          children: [
            FaIcon(icon,
                size: 12,
                color: isSelected ? AppColors.primary : AppColors.textMuted),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
