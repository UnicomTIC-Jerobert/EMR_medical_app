// lib/features/patients/presentation/medical_passport_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../data/patient_repository.dart';
import '../models/patient.dart';
import '../models/medical_profile.dart';

class MedicalPassportDialog extends ConsumerStatefulWidget {
  final Patient patient;
  final VoidCallback onProfileUpdated;

  const MedicalPassportDialog({
    super.key,
    required this.patient,
    required this.onProfileUpdated,
  });

  @override
  ConsumerState<MedicalPassportDialog> createState() => _MedicalPassportDialogState();
}

class _MedicalPassportDialogState extends ConsumerState<MedicalPassportDialog> {
  bool _isLoading = true;
  bool _isSaving = false;

  String _bloodGroup = 'Unknown';
  bool _isPregnant = false;
  List<AllergyItem> _allergies = [];
  List<String> _chronicConditions = [];
  List<String> _maintenanceMeds = [];
  List<String> _surgeries = [];
  final _implantsController = TextEditingController();

  // Inputs for adding new items
  final _allergenController = TextEditingController();
  final _reactionController = TextEditingController();
  String _allergySeverity = 'HIGH';

  final _conditionInputController = TextEditingController();
  final _medInputController = TextEditingController();
  final _surgeryInputController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _implantsController.dispose();
    _allergenController.dispose();
    _reactionController.dispose();
    _conditionInputController.dispose();
    _medInputController.dispose();
    _surgeryInputController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final profile = await ref.read(patientRepositoryProvider).getMedicalProfile(widget.patient.id);
    if (mounted) {
      setState(() {
        _bloodGroup = profile.bloodGroup;
        _isPregnant = profile.isPregnant;
        _allergies = List.from(profile.allergies);
        _chronicConditions = List.from(profile.chronicConditions);
        _maintenanceMeds = List.from(profile.maintenanceMeds);
        _surgeries = List.from(profile.surgeries);
        _implantsController.text = profile.implants;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);

    final updatedProfile = MedicalProfile(
      patientId: widget.patient.id,
      bloodGroup: _bloodGroup,
      isPregnant: _isPregnant,
      allergies: _allergies,
      chronicConditions: _chronicConditions,
      maintenanceMeds: _maintenanceMeds,
      surgeries: _surgeries,
      implants: _implantsController.text.trim().isEmpty ? 'None' : _implantsController.text.trim(),
      updatedAt: DateTime.now(),
    );

    await ref.read(patientRepositoryProvider).saveMedicalProfile(updatedProfile);

    if (mounted) {
      setState(() => _isSaving = false);
      Navigator.of(context).pop();
      widget.onProfileUpdated();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medical Passport & Safety Profile updated!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  void _addAllergy() {
    if (_allergenController.text.trim().isEmpty) return;
    setState(() {
      _allergies.add(AllergyItem(
        allergen: _allergenController.text.trim(),
        severity: _allergySeverity,
        reaction: _reactionController.text.trim().isEmpty ? 'Unspecified reaction' : _reactionController.text.trim(),
      ));
      _allergenController.clear();
      _reactionController.clear();
    });
  }

  void _addCondition(String val) {
    final clean = val.trim();
    if (clean.isNotEmpty && !_chronicConditions.contains(clean)) {
      setState(() => _chronicConditions.add(clean));
      _conditionInputController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.bgSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 780),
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
                      const FaIcon(FontAwesomeIcons.idCardClip, size: 18, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Clinical Medical Passport: ${widget.patient.fullName}", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          Text("ID: ${widget.patient.id} • DOB: ${widget.patient.dob} (${widget.patient.gender})", style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        ],
                      ),
                    ],
                  ),
                  IconButton(icon: const Icon(Icons.close, size: 20), onPressed: () => Navigator.of(context).pop()),
                ],
              ),
              const Divider(height: 24, color: AppColors.border),

              // Form Body
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                    : ListView(
                        children: [
                          // 1. Vital Flags (Blood Group & Pregnancy)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.border)),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 220,
                                  child: DropdownButtonFormField<String>(
                                    value: _bloodGroup,
                                    decoration: const InputDecoration(labelText: "Blood Group & Rh"),
                                    items: ['Unknown', 'O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-']
                                        .map((b) => DropdownMenuItem(value: b, child: Text(b, style: const TextStyle(fontWeight: FontWeight.bold))))
                                        .toList(),
                                    onChanged: (v) => setState(() => _bloodGroup = v!),
                                  ),
                                ),
                                const SizedBox(width: 24),
                                if (widget.patient.gender.toLowerCase() == 'female')
                                  Row(
                                    children: [
                                      Switch(
                                        value: _isPregnant,
                                        activeColor: const Color(0xFF9333EA),
                                        onChanged: (v) => setState(() => _isPregnant = v),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        "Patient is Pregnant (Strict Teratogenic Warning)",
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF7E22CE)),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          // 2. Structured Allergies
                          _buildSectionHeader("Structured Drug & Environmental Allergies", FontAwesomeIcons.triangleExclamation, AppColors.danger),
                          const SizedBox(height: 8),
                          if (_allergies.isEmpty)
                            const Text("No known drug allergies recorded.", style: TextStyle(color: AppColors.textLight, fontSize: 12))
                          else
                            ..._allergies.asMap().entries.map((entry) {
                              final idx = entry.key;
                              final a = entry.value;
                              final isHigh = a.severity == 'HIGH';
                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isHigh ? AppColors.dangerBg : AppColors.warningBg,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: isHigh ? const Color(0xFFFECACA) : const Color(0xFFFDE68A)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Text(a.allergen, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: isHigh ? AppColors.danger : AppColors.warning)),
                                        const SizedBox(width: 10),
                                        Text("(${a.reaction})", style: const TextStyle(fontSize: 12, color: AppColors.textMain)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4)),
                                          child: Text(a.severity, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: isHigh ? AppColors.danger : AppColors.warning)),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.close, size: 16),
                                          onPressed: () => setState(() => _allergies.removeAt(idx)),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),

                          const SizedBox(height: 8),

                          // Add Allergy Input Row
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: TextField(controller: _allergenController, decoration: const InputDecoration(hintText: "Allergen (e.g. Penicillin, Sulfa, Latex)")),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 3,
                                child: TextField(controller: _reactionController, decoration: const InputDecoration(hintText: "Reaction (e.g. Anaphylaxis, Hives)")),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 140,
                                child: DropdownButtonFormField<String>(
                                  value: _allergySeverity,
                                  decoration: const InputDecoration(),
                                  items: const [
                                    DropdownMenuItem(value: 'HIGH', child: Text('HIGH Risk', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold))),
                                    DropdownMenuItem(value: 'MODERATE', child: Text('Moderate')),
                                    DropdownMenuItem(value: 'MILD', child: Text('Mild')),
                                  ],
                                  onChanged: (v) => setState(() => _allergySeverity = v!),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(onPressed: _addAllergy, child: const Text("Add")),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // 3. Chronic Conditions
                          _buildSectionHeader("Chronic Conditions & Problem List", FontAwesomeIcons.notesMedical, AppColors.primary),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _chronicConditions.map((cond) {
                              return Chip(
                                label: Text(cond, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                backgroundColor: const Color(0xFFF1F5F9),
                                onDeleted: () => setState(() => _chronicConditions.remove(cond)),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _conditionInputController,
                                  onSubmitted: _addCondition,
                                  decoration: const InputDecoration(hintText: "Type condition (e.g. Hypertension, Asthma, Type 2 Diabetes) & press Enter..."),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(onPressed: () => _addCondition(_conditionInputController.text), child: const Text("Add")),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // 4. Implants & Surgeries
                          _buildSectionHeader("Past Surgeries & Implants", FontAwesomeIcons.screwdriverWrench, AppColors.textMuted),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _implantsController,
                            decoration: const InputDecoration(labelText: "Implants & Devices (Pacemakers, Stents, Joint Replacements)"),
                          ),
                        ],
                      ),
              ),

              const SizedBox(height: 16),

              // Footer
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text("Cancel")),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    icon: _isSaving
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const FaIcon(FontAwesomeIcons.check, size: 12),
                    label: const Text("Save Medical Passport"),
                    onPressed: _isSaving ? null : _handleSave,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        FaIcon(icon, size: 14, color: color),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
      ],
    );
  }
}