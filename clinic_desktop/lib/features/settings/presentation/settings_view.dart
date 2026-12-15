// lib/features/settings/presentation/settings_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../data/settings_repository.dart';
import '../models/clinic_settings.dart';
import 'settings_providers.dart';

class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  final _clinicNameCtrl = TextEditingController();
  final _clinicAddressCtrl = TextEditingController();
  final _clinicPhoneCtrl = TextEditingController();
  final _clinicTaglineCtrl = TextEditingController();

  final _doctorNameCtrl = TextEditingController();
  final _doctorQualCtrl = TextEditingController();
  final _doctorSpecialtyCtrl = TextEditingController();
  final _doctorRegNumCtrl = TextEditingController();

  bool _isLoaded = false;
  bool _isSaving = false;

  void _populate(ClinicSettings settings) {
    if (!_isLoaded) {
      _clinicNameCtrl.text = settings.clinicName;
      _clinicAddressCtrl.text = settings.clinicAddress;
      _clinicPhoneCtrl.text = settings.clinicPhone;
      _clinicTaglineCtrl.text = settings.clinicTagline;

      _doctorNameCtrl.text = settings.doctorName;
      _doctorQualCtrl.text = settings.doctorQualifications;
      _doctorSpecialtyCtrl.text = settings.doctorSpecialty;
      _doctorRegNumCtrl.text = settings.doctorRegNumber;
      _isLoaded = true;
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    try {
      final updated = ClinicSettings(
        clinicName: _clinicNameCtrl.text.trim(),
        clinicAddress: _clinicAddressCtrl.text.trim(),
        clinicPhone: _clinicPhoneCtrl.text.trim(),
        clinicTagline: _clinicTaglineCtrl.text.trim(),
        doctorName: _doctorNameCtrl.text.trim(),
        doctorQualifications: _doctorQualCtrl.text.trim(),
        doctorSpecialty: _doctorSpecialtyCtrl.text.trim(),
        doctorRegNumber: _doctorRegNumCtrl.text.trim(),
      );

      await ref.read(settingsRepositoryProvider).updateClinicSettings(updated);
      ref.invalidate(clinicSettingsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Clinic & Doctor details saved successfully!"),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to save settings: $e"),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _clinicNameCtrl.dispose();
    _clinicAddressCtrl.dispose();
    _clinicPhoneCtrl.dispose();
    _clinicTaglineCtrl.dispose();
    _doctorNameCtrl.dispose();
    _doctorQualCtrl.dispose();
    _doctorSpecialtyCtrl.dispose();
    _doctorRegNumCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(clinicSettingsProvider);

    return settingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text("Error loading settings: $e")),
      data: (settings) {
        _populate(settings);

        return ListView(
          children: [
            // Header Bar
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
                  const Row(
                    children: [
                      FaIcon(FontAwesomeIcons.gear,
                          color: AppColors.primary, size: 20),
                      SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Clinic & Doctor Profile Settings",
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            "Customize the clinic name, address, and doctor details printed on prescriptions & PDF invoices",
                            style: TextStyle(
                                fontSize: 12.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    icon: _isSaving
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.save, size: 16),
                    label: const Text("Save Changes"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 12),
                    ),
                    onPressed: _isSaving ? null : _saveSettings,
                  ),
                ],
              ),
            ),

            // Two-Column Form Layout
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Column: Clinic Profile
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.bgSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            FaIcon(FontAwesomeIcons.hospital,
                                size: 16, color: AppColors.primary),
                            SizedBox(width: 10),
                            Text(
                              "Clinic / Hospital Details",
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Printed at the top header of prescriptions and receipts",
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1, color: AppColors.border),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _clinicNameCtrl,
                          decoration: const InputDecoration(
                            labelText: "Clinic / Hospital Name *",
                            hintText: "e.g. Apex Medical Care",
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _clinicAddressCtrl,
                          decoration: const InputDecoration(
                            labelText: "Clinic Address *",
                            hintText: "e.g. 124 Galle Road, Colombo 03",
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _clinicPhoneCtrl,
                          decoration: const InputDecoration(
                            labelText: "Clinic Contact Telephone *",
                            hintText: "e.g. +94 11 234 5678",
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _clinicTaglineCtrl,
                          decoration: const InputDecoration(
                            labelText: "Tagline / Department Subheading",
                            hintText:
                                "e.g. Outpatient Medical Consultation File",
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 20),

                // Right Column: Doctor / Physician Details
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.bgSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            FaIcon(FontAwesomeIcons.userDoctor,
                                size: 16, color: Color(0xFF7E22CE)),
                            SizedBox(width: 10),
                            Text(
                              "Attending Doctor / Physician Details",
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Printed at the top right and signature block",
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1, color: AppColors.border),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _doctorNameCtrl,
                          decoration: const InputDecoration(
                            labelText: "Doctor Full Name *",
                            hintText: "e.g. Dr. Arthur Vance",
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _doctorQualCtrl,
                          decoration: const InputDecoration(
                            labelText: "Doctor Qualifications *",
                            hintText: "e.g. MBBS, MD (Internal Medicine)",
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _doctorSpecialtyCtrl,
                          decoration: const InputDecoration(
                            labelText: "Designation / Specialty *",
                            hintText: "e.g. Consultant Physician",
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _doctorRegNumCtrl,
                          decoration: const InputDecoration(
                            labelText: "Medical Council Registration # *",
                            hintText: "e.g. SLMC #948201",
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
