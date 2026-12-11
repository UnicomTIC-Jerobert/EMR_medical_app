// lib/features/patients/presentation/active_patient_banner.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../data/patient_repository.dart';
import '../models/medical_profile.dart';
import 'patient_providers.dart';
import 'medical_passport_dialog.dart';
import '../../consultation/presentation/patient_history_dialog.dart';

class ActivePatientBanner extends ConsumerStatefulWidget {
  const ActivePatientBanner({super.key});

  @override
  ConsumerState<ActivePatientBanner> createState() =>
      _ActivePatientBannerState();
}

class _ActivePatientBannerState extends ConsumerState<ActivePatientBanner> {
  MedicalProfile? _medicalProfile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final patient = ref.read(activePatientProvider);
    if (patient != null) {
      final profile = await ref
          .read(patientRepositoryProvider)
          .getMedicalProfile(patient.id);
      if (mounted) setState(() => _medicalProfile = profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final patient = ref.watch(activePatientProvider);

    // Refresh profile when patient selection changes
    ref.listen(activePatientProvider, (prev, next) {
      if (next != null) {
        _loadProfile();
      } else {
        setState(() => _medicalProfile = null);
      }
    });

    if (patient == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border, style: BorderStyle.solid),
        ),
        child: const Column(
          children: [
            FaIcon(FontAwesomeIcons.magnifyingGlass,
                size: 28, color: AppColors.textLight),
            SizedBox(height: 12),
            Text("No Active Patient Selected",
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.textMain)),
            SizedBox(height: 4),
            Text(
                "Search by Mobile number, Name, or Date of Birth above to start consultation.",
                style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primaryLight,
                child: Text(
                  patient.fullName[0].toUpperCase(),
                  style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18),
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(patient.fullName,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMain)),
                      const SizedBox(width: 8),
                      Text(
                          "(${patient.gender}, ${patient.age} yrs • DOB: ${patient.dob})",
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted)),

                      // 1. Pregnant Red Flag
                      if (_medicalProfile?.isPregnant == true) ...[
                        const SizedBox(width: 8),
                        _buildBadge(
                            "PREGNANT",
                            const Color(0xFFF3E8FF),
                            const Color(0xFF7E22CE),
                            FontAwesomeIcons.personPregnant),
                      ],

                      // 2. High-Risk Allergy Badges
                      if (_medicalProfile != null)
                        ..._medicalProfile!.allergies.map((a) {
                          final isHigh = a.severity == 'HIGH';
                          return Padding(
                            padding: const EdgeInsets.only(left: 6.0),
                            child: _buildBadge(
                              "${a.allergen} (${a.reaction})",
                              isHigh ? AppColors.dangerBg : AppColors.warningBg,
                              isHigh ? AppColors.danger : AppColors.warning,
                              FontAwesomeIcons.triangleExclamation,
                            ),
                          );
                        }),

                      // 3. Chronic Condition Badges
                      if (_medicalProfile != null)
                        ..._medicalProfile!.chronicConditions.map((cond) {
                          return Padding(
                            padding: const EdgeInsets.only(left: 6.0),
                            child: _buildBadge(
                                cond,
                                const Color(0xFFF1F5F9),
                                const Color(0xFF334155),
                                FontAwesomeIcons.notesMedical),
                          );
                        }),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text("ID: ${patient.id}",
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 14),
                      Text("Mobile: ${patient.mobile}",
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(width: 14),
                      Text("Blood: ${_medicalProfile?.bloodGroup ?? 'Unknown'}",
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary)),
                      if (patient.address != null) ...[
                        const SizedBox(width: 14),
                        Text("Address: ${patient.address}",
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textMuted)),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Actions
          Row(
            children: [
              // Medical Passport Button
              ElevatedButton.icon(
                icon: const FaIcon(FontAwesomeIcons.idCardClip, size: 12),
                label: const Text("Medical Passport"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF1F5F9),
                  foregroundColor: AppColors.textMain,
                  elevation: 0,
                  side: const BorderSide(color: AppColors.border),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => MedicalPassportDialog(
                      patient: patient,
                      onProfileUpdated: _loadProfile,
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),

              // Past Records Button
              ElevatedButton.icon(
                icon: const FaIcon(FontAwesomeIcons.clockRotateLeft, size: 12),
                label: const Text("Past Records"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: AppColors.primary,
                  elevation: 0,
                  side: const BorderSide(color: Color(0xFFBFDBFE)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => PatientHistoryDialog(patient: patient),
                  );
                },
              ),
              const SizedBox(width: 8),

              OutlinedButton.icon(
                icon: const Icon(Icons.close, size: 14),
                label: const Text("Change Patient"),
                onPressed: () =>
                    ref.read(activePatientProvider.notifier).state = null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String label, Color bg, Color text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FaIcon(icon, size: 9, color: text),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: text, fontSize: 10.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
