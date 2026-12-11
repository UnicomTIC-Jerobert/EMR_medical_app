// lib/features/patients/presentation/patient_registration_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../data/patient_repository.dart';
import 'patient_providers.dart';

class PatientRegistrationDialog extends ConsumerStatefulWidget {
  const PatientRegistrationDialog({super.key});

  @override
  ConsumerState<PatientRegistrationDialog> createState() =>
      _PatientRegistrationDialogState();
}

class _PatientRegistrationDialogState
    extends ConsumerState<PatientRegistrationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _dobController = TextEditingController();
  final _addressController = TextEditingController();
  final _emergencyController = TextEditingController();

  String _gender = 'Male';
  int? _calculatedAge;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _dobController.dispose();
    _addressController.dispose();
    _emergencyController.dispose();
    super.dispose();
  }

  void _calculateAgeFromDob(String text) {
    try {
      final birth = DateTime.parse(text.trim());
      final now = DateTime.now();
      int a = now.year - birth.year;
      if (now.month < birth.month ||
          (now.month == birth.month && now.day < birth.day)) {
        a--;
      }
      setState(() => _calculatedAge = a >= 0 ? a : 0);
    } catch (_) {
      setState(() => _calculatedAge = null);
    }
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 25)),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      final formatted = DateFormat('yyyy-MM-dd').format(picked);
      _dobController.text = formatted;
      _calculateAgeFromDob(formatted);
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final newPatient =
          await ref.read(patientRepositoryProvider).createPatient(
                fullName: _nameController.text.trim(),
                mobile: _mobileController.text.trim(),
                dob: _dobController.text.trim(),
                gender: _gender,
                address: _addressController.text.trim(),
                emergencyContact: _emergencyController.text.trim(),
              );

      ref.read(activePatientProvider.notifier).state = newPatient;

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Patient ${newPatient.fullName} registered!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.bgSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        FaIcon(FontAwesomeIcons.userPlus,
                            size: 16, color: AppColors.primary),
                        SizedBox(width: 10),
                        Text(
                          "Register New Patient (Administrative)",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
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

                // Full Name
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                      labelText: "Full Name *", hintText: "e.g. John Doe"),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 14),

                // Mobile & Date of Birth
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _mobileController,
                        decoration: const InputDecoration(
                            labelText: "Mobile Number *",
                            hintText: "10-digit number"),
                        validator: (v) => v == null || v.trim().length < 7
                            ? "Invalid mobile"
                            : null,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TextFormField(
                        controller: _dobController,
                        onChanged: _calculateAgeFromDob,
                        decoration: InputDecoration(
                          labelText: "Date of Birth *",
                          hintText: "YYYY-MM-DD",
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_month,
                                size: 18, color: AppColors.primary),
                            onPressed: _pickDob,
                          ),
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? "Required" : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Gender & Live Calculated Age
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _gender,
                        decoration: const InputDecoration(labelText: "Gender"),
                        items: ['Male', 'Female', 'Other']
                            .map((g) =>
                                DropdownMenuItem(value: g, child: Text(g)))
                            .toList(),
                        onChanged: (v) => setState(() => _gender = v!),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Calculated Age:",
                                style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textMuted)),
                            Text(
                              _calculatedAge != null
                                  ? "$_calculatedAge years"
                                  : "—",
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: _calculatedAge != null
                                    ? AppColors.primary
                                    : AppColors.textLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _emergencyController,
                  decoration: const InputDecoration(
                      labelText: "Emergency Contact", hintText: "Name & Phone"),
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(
                      labelText: "Address", hintText: "Street, City"),
                ),
                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text("Cancel")),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _handleSave,
                      child: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text("Save & Start Consultation"),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
