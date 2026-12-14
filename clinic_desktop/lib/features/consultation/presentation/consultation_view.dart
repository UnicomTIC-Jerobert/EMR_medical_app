// lib/features/consultation/presentation/consultation_view.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../patients/models/patient.dart';
import '../../inventory/data/medicine_repository.dart';
import '../../inventory/models/medicine.dart';
import '../models/visit_models.dart';
import 'prescription_pdf_dialog.dart';
import '../data/visit_repository.dart';
import '../../queue/data/queue_repository.dart';
import '../../queue/presentation/queue_providers.dart';
import '../../billing/presentation/billing_providers.dart';
import '../../billing/models/billing_models.dart';

class PrescriptionRowState {
  final String id;
  final TextEditingController medicineController;
  final TextEditingController dosageController;
  final TextEditingController durationController;
  final TextEditingController instructionsController;
  Medicine? selectedMedicine;
  String frequency;

  PrescriptionRowState({
    required this.id,
    required this.medicineController,
    required this.dosageController,
    required this.durationController,
    required this.instructionsController,
    this.selectedMedicine,
    this.frequency = '1-0-1',
  });

  void dispose() {
    medicineController.dispose();
    dosageController.dispose();
    durationController.dispose();
    instructionsController.dispose();
  }
}

class CustomParamState {
  final String id;
  final TextEditingController keyController;
  final TextEditingController valueController;

  CustomParamState({
    required this.id,
    required this.keyController,
    required this.valueController,
  });

  void dispose() {
    keyController.dispose();
    valueController.dispose();
  }
}

class ConsultationView extends ConsumerStatefulWidget {
  final Patient patient;
  final VoidCallback onFinalized;

  const ConsultationView({
    super.key,
    required this.patient,
    required this.onFinalized,
  });

  @override
  ConsumerState<ConsultationView> createState() => _ConsultationViewState();
}

class _ConsultationViewState extends ConsumerState<ConsultationView> {
  DateTime _consultationDate = DateTime.now();

  final _bpController = TextEditingController(text: '120/80');
  final _pulseController = TextEditingController(text: '72');
  final _tempController = TextEditingController(text: '98.4');
  final _weightController = TextEditingController(text: '70');
  final _spo2Controller = TextEditingController(text: '99');
  final _complaintsController = TextEditingController();

  final List<CustomParamState> _customParams = [];
  final List<PrescriptionRowState> _rows = [];

  // DOCTOR'S TAGGED BILLABLE SERVICES / PROCEDURES
  final List<BillableService> _selectedServices = [];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _addPrescriptionRow();
  }

  @override
  void dispose() {
    _bpController.dispose();
    _pulseController.dispose();
    _tempController.dispose();
    _weightController.dispose();
    _spo2Controller.dispose();
    _complaintsController.dispose();
    for (var p in _customParams) {
      p.dispose();
    }
    for (var r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  void _addPrescriptionRow() {
    setState(() {
      _rows.add(
        PrescriptionRowState(
          id: UniqueKey().toString(),
          medicineController: TextEditingController(),
          dosageController: TextEditingController(text: '1 tab'),
          durationController: TextEditingController(text: '5'),
          instructionsController: TextEditingController(text: 'After meals'),
        ),
      );
    });
  }

  void _removePrescriptionRow(int index) {
    if (_rows.length == 1) return;
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
    });
  }

  void _addCustomParam() {
    setState(() {
      _customParams.add(
        CustomParamState(
          id: UniqueKey().toString(),
          keyController: TextEditingController(),
          valueController: TextEditingController(),
        ),
      );
    });
  }

  void _removeCustomParam(int index) {
    setState(() {
      final removed = _customParams.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _consultationDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _consultationDate = picked);
    }
  }

  void _toggleService(BillableService srv) {
    setState(() {
      if (_selectedServices.any((s) => s.id == srv.id)) {
        _selectedServices.removeWhere((s) => s.id == srv.id);
      } else {
        _selectedServices.add(srv);
      }
    });
  }

  Future<void> _handleFinalize() async {
    for (var r in _rows) {
      if (r.medicineController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Please select or enter medicine names for all rows.'),
            backgroundColor: AppColors.warning,
          ),
        );
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      final Map<String, String> customNotesMap = {};
      for (var param in _customParams) {
        if (param.keyController.text.trim().isNotEmpty) {
          customNotesMap[param.keyController.text.trim()] =
              param.valueController.text.trim();
        }
      }

      // Encode doctor's recommended procedures into JSON
      if (_selectedServices.isNotEmpty) {
        customNotesMap['billable_services'] = jsonEncode(
          _selectedServices
              .map((s) => {
                    'service_id': s.id,
                    'service_name': s.name,
                    'unit_price': s.standardPrice,
                    'quantity': 1,
                  })
              .toList(),
        );
      }

      final clinicalData = ClinicalData(
        bp: _bpController.text.trim(),
        pulse: _pulseController.text.trim(),
        temperature: _tempController.text.trim(),
        weight: _weightController.text.trim(),
        spo2: _spo2Controller.text.trim(),
        customNotes: customNotesMap,
      );

      final presItems = _rows.map((r) {
        final isExternal = r.selectedMedicine == null;
        final cleanName = r.medicineController.text.trim();
        return PrescriptionItem(
          id: r.id,
          medicineId: r.selectedMedicine?.id ?? 0,
          medicineName: isExternal && !cleanName.contains("(Outside)")
              ? "$cleanName (Outside)"
              : cleanName,
          dosage: r.dosageController.text.trim(),
          frequency: r.frequency,
          durationDays: int.tryParse(r.durationController.text) ?? 5,
          instructions: r.instructionsController.text.trim(),
        );
      }).toList();

      final visitRef =
          "VISIT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}";

      // 1. Save visit record with consultation date & atomic FEFO dispensing
      await ref.read(visitRepositoryProvider).saveVisit(
            visitId: visitRef,
            patientId: widget.patient.id,
            visitDate: _consultationDate.toIso8601String(),
            chiefComplaints: _complaintsController.text.trim(),
            clinicalData: clinicalData,
            prescriptions: presItems,
          );

      // 2. OPD QUEUE LIFECYCLE: Transition to PHARMACY_PENDING
      final activeQueueItem = ref.read(activeConsultationQueueItemProvider);
      if (activeQueueItem != null) {
        await ref
            .read(queueRepositoryProvider)
            .sendToPharmacy(activeQueueItem.id, visitRef);
        ref.read(activeConsultationQueueItemProvider.notifier).state = null;
      }

      // 3. Refresh inventory cache
      await ref.read(medicineRepositoryProvider).loadFromDatabase();

      // 4. Show Native PDF Preview Dialog
      if (mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => PrescriptionPdfDialog(
            patient: widget.patient,
            clinicalData: clinicalData,
            complaints: _complaintsController.text.trim(),
            items: presItems,
            visitRef: visitRef,
          ),
        );

        // 5. Clear consultation session
        widget.onFinalized();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save consultation: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        DateFormat('EEEE, dd MMMM yyyy').format(_consultationDate);
    final servicesAsync = ref.watch(billableServicesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. CONSULTATION DATE SELECTION BAR
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          margin: const EdgeInsets.only(bottom: 20),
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
                  const FaIcon(FontAwesomeIcons.calendarDay,
                      size: 15, color: AppColors.primary),
                  const SizedBox(width: 10),
                  const Text("Consultation Date: ",
                      style: TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13.5)),
                  Text(formattedDate,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.primary)),
                ],
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.edit_calendar, size: 16),
                label: const Text("Change Date"),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  textStyle: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
                onPressed: _pickDate,
              ),
            ],
          ),
        ),

        // 2. SEPARATE LEFT & RIGHT: CHIEF COMPLAINTS (LEFT) VS VITALS & DYNAMIC FIELDS (RIGHT)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // LEFT CARD: Spacious Chief Complaints & Clinical Findings Textarea
            Expanded(
              flex: 5,
              child: _buildCard(
                title: "Chief Complaints, Clinical History & Findings",
                icon: FontAwesomeIcons.clipboardUser,
                iconColor: AppColors.primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Enter patient symptoms, history of presenting illness, examination findings, and provisional diagnosis:",
                      style:
                          TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _complaintsController,
                      minLines: 8,
                      maxLines: 12,
                      decoration: const InputDecoration(
                        hintText:
                            "e.g. Patient presents with high-grade fever, sore throat and body ache for 3 days.\nOn examination: Pharyngeal congestion (+), chest clear, abdomen soft...",
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 16),

            // RIGHT CARD: Vitals & Custom Clinical Parameters Grid
            Expanded(
              flex: 5,
              child: _buildCard(
                title: "Vitals & Dynamic Observations (NoSQL)",
                icon: FontAwesomeIcons.heartPulse,
                iconColor: AppColors.danger,
                trailing: OutlinedButton.icon(
                  icon: const FaIcon(FontAwesomeIcons.plus, size: 10),
                  label: const Text("Custom Field"),
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    textStyle: const TextStyle(fontSize: 11.5),
                  ),
                  onPressed: _addCustomParam,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Grid Row 1: BP & Pulse
                    Row(
                      children: [
                        Expanded(
                            child: _buildVitalInput(
                                "BP (mmHg)", _bpController, "120/80")),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _buildVitalInput(
                                "Pulse (bpm)", _pulseController, "72")),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Grid Row 2: Temp & SpO2
                    Row(
                      children: [
                        Expanded(
                            child: _buildVitalInput(
                                "Temp (°F)", _tempController, "98.4")),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _buildVitalInput(
                                "SpO2 (%)", _spo2Controller, "99")),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Grid Row 3: Weight
                    Row(
                      children: [
                        Expanded(
                            child: _buildVitalInput(
                                "Weight (kg)", _weightController, "70")),
                        const SizedBox(width: 12),
                        const Expanded(
                            child: SizedBox()), // Balances row layout
                      ],
                    ),

                    // Dynamic Custom Specialty Fields (SQLite JSON)
                    if (_customParams.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12.0),
                        child: Divider(color: AppColors.border),
                      ),
                      const Text(
                        "Custom Specialty Fields:",
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 8),
                      ..._customParams.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final item = entry.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 140,
                                child: TextField(
                                  controller: item.keyController,
                                  decoration: const InputDecoration(
                                      hintText: "Field (e.g. Sugar)"),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: item.valueController,
                                  decoration: const InputDecoration(
                                      hintText: "Value (e.g. 110 mg/dL)"),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                icon: const FaIcon(FontAwesomeIcons.trashCan,
                                    size: 13, color: AppColors.danger),
                                onPressed: () => _removeCustomParam(idx),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // 3. CLINICAL PROCEDURES & BILLABLE SUPPLIES ADMINISTERED
        _buildCard(
          title: "Procedures & Consumables Administered in Room",
          icon: FontAwesomeIcons.syringe,
          iconColor: const Color(0xFF7E22CE),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Tag billable procedures or supplies performed during this visit. They will transfer directly to the checkout counter:",
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              servicesAsync.when(
                data: (services) {
                  if (services.isEmpty) {
                    return const Text(
                      "No procedures registered yet. Add them in Pricing & Services catalog.",
                      style:
                          TextStyle(fontSize: 12, color: AppColors.textMuted),
                    );
                  }
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: services.map((s) {
                      final isSelected =
                          _selectedServices.any((item) => item.id == s.id);
                      return FilterChip(
                        selected: isSelected,
                        label: Text(
                          "${s.name} (\$${s.standardPrice.toStringAsFixed(2)})",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color:
                                isSelected ? Colors.white : AppColors.textMain,
                          ),
                        ),
                        selectedColor: const Color(0xFF7E22CE),
                        checkmarkColor: Colors.white,
                        onSelected: (_) => _toggleService(s),
                      );
                    }).toList(),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text("Failed to load services: $e",
                    style: const TextStyle(color: Colors.red, fontSize: 12)),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // 4. DYNAMIC PRESCRIPTION TABLE
        _buildCard(
          title:
              "Prescription Items (In-Clinic Stock & Outside Non-Inventory Medicines)",
          icon: FontAwesomeIcons.pills,
          iconColor: AppColors.primary,
          trailing: ElevatedButton.icon(
            icon: const FaIcon(FontAwesomeIcons.plus, size: 11),
            label: const Text("Add Medicine Row"),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              textStyle: const TextStyle(fontSize: 12),
            ),
            onPressed: _addPrescriptionRow,
          ),
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  children: [
                    Expanded(
                        flex: 4,
                        child: Text("Medicine Name (Type or Select)",
                            style: _headerStyle)),
                    SizedBox(width: 8),
                    Expanded(
                        flex: 2, child: Text("Dosage", style: _headerStyle)),
                    SizedBox(width: 8),
                    Expanded(
                        flex: 2, child: Text("Frequency", style: _headerStyle)),
                    SizedBox(width: 8),
                    Expanded(flex: 1, child: Text("Days", style: _headerStyle)),
                    SizedBox(width: 8),
                    Expanded(
                        flex: 3,
                        child: Text("Instructions", style: _headerStyle)),
                    SizedBox(
                        width: 44,
                        child: Center(child: Text("", style: _headerStyle))),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _rows.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final row = _rows[index];
                  final isOutside = row.selectedMedicine == null &&
                      row.medicineController.text.trim().isNotEmpty;

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Medicine Autocomplete
                      Expanded(
                        flex: 4,
                        child: Autocomplete<Medicine>(
                          displayStringForOption: (m) => m.brandName,
                          optionsBuilder: (textVal) async {
                            if (textVal.text.trim().isEmpty) return const [];
                            return await ref
                                .read(medicineRepositoryProvider)
                                .semanticSearch(textVal.text);
                          },
                          onSelected: (Medicine med) {
                            row.selectedMedicine = med;
                            row.medicineController.text = med.brandName;
                            setState(() {});
                          },
                          fieldViewBuilder: (ctx, ctrl, fNode, _) {
                            if (row.medicineController.text.isNotEmpty &&
                                ctrl.text.isEmpty) {
                              ctrl.text = row.medicineController.text;
                            }
                            ctrl.addListener(() {
                              if (row.selectedMedicine != null &&
                                  ctrl.text.trim() !=
                                      row.selectedMedicine!.brandName) {
                                row.selectedMedicine = null;
                              }
                              row.medicineController.text = ctrl.text;
                              setState(() {});
                            });

                            return TextField(
                              controller: ctrl,
                              focusNode: fNode,
                              decoration: InputDecoration(
                                hintText:
                                    "Search stock or type outside medicine...",
                                suffixIcon: row.selectedMedicine != null
                                    ? Padding(
                                        padding:
                                            const EdgeInsets.only(right: 8.0),
                                        child: Center(
                                          widthFactor: 1,
                                          child: _buildStockBadge(
                                            row.selectedMedicine!.totalStock,
                                            row.selectedMedicine!
                                                .activeSellingPrice,
                                            row.selectedMedicine!.unitType,
                                          ),
                                        ),
                                      )
                                    : (isOutside
                                        ? Padding(
                                            padding: const EdgeInsets.only(
                                                right: 8.0),
                                            child: Center(
                                              widthFactor: 1,
                                              child: _buildOutsideBadge(),
                                            ),
                                          )
                                        : null),
                              ),
                            );
                          },
                          optionsViewBuilder: (context, onSelected, options) {
                            return Align(
                              alignment: Alignment.topLeft,
                              child: Material(
                                elevation: 8,
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  width: 400,
                                  constraints:
                                      const BoxConstraints(maxHeight: 260),
                                  decoration: BoxDecoration(
                                    color: AppColors.bgSurface,
                                    border: Border.all(color: AppColors.border),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: ListView.separated(
                                    padding: EdgeInsets.zero,
                                    itemCount: options.length,
                                    separatorBuilder: (_, __) => const Divider(
                                        height: 1, color: AppColors.border),
                                    itemBuilder: (context, i) {
                                      final med = options.elementAt(i);
                                      return ListTile(
                                        dense: true,
                                        title: Text(med.brandName,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13)),
                                        subtitle: Text(
                                            "${med.genericName} • ${med.category}",
                                            style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.textMuted)),
                                        trailing: _buildStockBadge(
                                            med.totalStock,
                                            med.activeSellingPrice,
                                            med.unitType),
                                        onTap: () => onSelected(med),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Dosage
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: row.dosageController,
                          decoration:
                              const InputDecoration(hintText: "500mg / 1 tab"),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Frequency
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          value: row.frequency,
                          decoration: const InputDecoration(),
                          items: const [
                            DropdownMenuItem(
                                value: '1-0-1', child: Text('1-0-1 (BID)')),
                            DropdownMenuItem(
                                value: '1-1-1', child: Text('1-1-1 (TID)')),
                            DropdownMenuItem(
                                value: '1-0-0', child: Text('1-0-0 (Morn)')),
                            DropdownMenuItem(
                                value: '0-0-1', child: Text('0-0-1 (Night)')),
                            DropdownMenuItem(
                                value: 'SOS', child: Text('SOS (As Needed)')),
                          ],
                          onChanged: (v) => setState(() => row.frequency = v!),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Days
                      Expanded(
                        flex: 1,
                        child: TextField(
                          controller: row.durationController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: "5"),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Instructions
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: row.instructionsController,
                          decoration:
                              const InputDecoration(hintText: "After meals"),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Delete Row
                      SizedBox(
                        width: 44,
                        child: IconButton(
                          icon: const FaIcon(FontAwesomeIcons.xmark,
                              size: 14, color: AppColors.danger),
                          onPressed: _rows.length > 1
                              ? () => _removePrescriptionRow(index)
                              : null,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Action Bar - Right-aligned Finalize Button
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                icon: _isSaving
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const FaIcon(FontAwesomeIcons.check, size: 13),
                label: const Text("Finalize Consultation & Print"),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                ),
                onPressed: _isSaving ? null : _handleFinalize,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static const TextStyle _headerStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppColors.textMain,
  );

  Widget _buildVitalInput(
      String label, TextEditingController ctrl, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted)),
        const SizedBox(height: 4),
        TextField(
            controller: ctrl, decoration: InputDecoration(hintText: hint)),
      ],
    );
  }

  Widget _buildStockBadge(int stock, double price, String unit) {
    final isLow = stock <= 20;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isLow ? AppColors.warningBg : AppColors.successBg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        "$stock $unit • \$${price.toStringAsFixed(2)}",
        style: TextStyle(
          color: isLow ? AppColors.warning : AppColors.success,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildOutsideBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E8FF),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFE9D5FF)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FaIcon(FontAwesomeIcons.arrowUpRightFromSquare,
              size: 9, color: Color(0xFF7E22CE)),
          SizedBox(width: 4),
          Text(
            "Outside Pharmacy",
            style: TextStyle(
              color: Color(0xFF7E22CE),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
              color: Color(0xFFFAFBFC),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    FaIcon(icon, size: 14, color: iconColor),
                    const SizedBox(width: 10),
                    Text(title,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                  ],
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: child,
          ),
        ],
      ),
    );
  }
}
