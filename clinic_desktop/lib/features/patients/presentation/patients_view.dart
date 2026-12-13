// lib/features/patients/presentation/patients_view.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../data/patient_repository.dart';
import '../models/patient.dart';
import 'patient_registration_dialog.dart';
import '../../consultation/presentation/patient_history_dialog.dart';
import '../../queue/data/queue_repository.dart';
import '../../queue/presentation/queue_providers.dart'; // <-- 1. Added provider import

class PatientsView extends ConsumerStatefulWidget {
  final VoidCallback onStartConsultation;

  const PatientsView({super.key, required this.onStartConsultation});

  @override
  ConsumerState<PatientsView> createState() => _PatientsViewState();
}

class _PatientsViewState extends ConsumerState<PatientsView> {
  final _searchController = TextEditingController();
  List<Patient> _patients = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPatients([String? query]) async {
    setState(() => _isLoading = true);
    final repo = ref.read(patientRepositoryProvider);

    if (query != null && query.trim().length >= 2) {
      _patients = await repo.searchPatients(query.trim());
    } else {
      _patients = await repo.getAllPatients();
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        // 1. Top Control Bar (Search + Register)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              width: 420,
              child: TextField(
                controller: _searchController,
                onChanged: (val) => _loadPatients(val),
                decoration: InputDecoration(
                  hintText: "Search patients by Name, Mobile, or DOB...",
                  prefixIcon: const Icon(Icons.search,
                      size: 18, color: AppColors.textMuted),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16),
                          onPressed: () {
                            _searchController.clear();
                            _loadPatients();
                          },
                        )
                      : null,
                ),
              ),
            ),
            ElevatedButton.icon(
              icon: const FaIcon(FontAwesomeIcons.userPlus, size: 12),
              label: const Text("Register Patient"),
              onPressed: () async {
                await showDialog(
                  context: context,
                  builder: (context) => const PatientRegistrationDialog(),
                );
                _loadPatients();
              },
            ),
          ],
        ),

        const SizedBox(height: 16),

        // 2. Patient Directory Table
        Container(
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
            children: [
              // Table Header
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: const Row(
                  children: [
                    SizedBox(
                        width: 80, child: Text("ID", style: _tblHeaderStyle)),
                    Expanded(
                        flex: 3,
                        child: Text("Patient Name", style: _tblHeaderStyle)),
                    Expanded(
                        flex: 2, child: Text("Mobile", style: _tblHeaderStyle)),
                    Expanded(
                        flex: 2,
                        child: Text("DOB & Gender", style: _tblHeaderStyle)),
                    Expanded(
                        flex: 3,
                        child: Text("Emergency Contact / Address",
                            style: _tblHeaderStyle)),
                    SizedBox(
                        width: 210,
                        child: Text("Actions",
                            textAlign: TextAlign.right,
                            style: _tblHeaderStyle)),
                  ],
                ),
              ),

              // Table Body
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(40.0),
                  child:
                      Center(child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else if (_patients.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(40.0),
                  child: Center(
                    child: Text("No patients found.",
                        style: TextStyle(color: AppColors.textMuted)),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _patients.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AppColors.border),
                  itemBuilder: (context, index) {
                    final patient = _patients[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          // ID
                          SizedBox(
                            width: 80,
                            child: Text(patient.id,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5)),
                          ),
                          // Name
                          Expanded(
                            flex: 3,
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: AppColors.primaryLight,
                                  child: Text(
                                    patient.fullName[0].toUpperCase(),
                                    style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(patient.fullName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5)),
                              ],
                            ),
                          ),
                          // Mobile
                          Expanded(
                            flex: 2,
                            child: Text(patient.mobile,
                                style: const TextStyle(
                                    fontSize: 13, color: AppColors.textMuted)),
                          ),
                          // DOB & Gender with auto-calculated age
                          Expanded(
                            flex: 2,
                            child: Text(
                              "${patient.age} yrs (${patient.gender}) • ${patient.dob}",
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w500),
                            ),
                          ),
                          // Emergency Contact / Address
                          Expanded(
                            flex: 3,
                            child: Text(
                              patient.emergencyContact ??
                                  patient.address ??
                                  "—",
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textMuted),
                            ),
                          ),
                          // Action Buttons: [History] & [+ Check In]
                          SizedBox(
                            width: 210,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                // 1. Past Records / History Dialog Button
                                OutlinedButton.icon(
                                  icon: const FaIcon(
                                      FontAwesomeIcons.clockRotateLeft,
                                      size: 11),
                                  label: const Text("History"),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    textStyle: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500),
                                  ),
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (_) => PatientHistoryDialog(
                                          patient: patient),
                                    );
                                  },
                                ),
                                const SizedBox(width: 6),

                                // 2. Check In / Issue Token Button
                                ElevatedButton.icon(
                                  icon: const FaIcon(FontAwesomeIcons.userCheck,
                                      size: 11),
                                  label: const Text("Check In"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    textStyle: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  onPressed: () async {
                                    try {
                                      final result = await ref
                                          .read(queueRepositoryProvider)
                                          .checkInPatient(patient.id);

                                      // 2. Instantly refresh the doctor queue cache
                                      ref.invalidate(todayQueueProvider);

                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                "${patient.fullName} checked in as Token #${result['tokenNumber']}!"),
                                            backgroundColor: AppColors.success,
                                            duration:
                                                const Duration(seconds: 3),
                                          ),
                                        );
                                      }
                                    } on DioException catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                e.response?.data['detail'] ??
                                                    "Check-in failed."),
                                            backgroundColor: AppColors.danger,
                                            duration:
                                                const Duration(seconds: 4),
                                          ),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }

  static const TextStyle _tblHeaderStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppColors.textMuted,
  );
}
