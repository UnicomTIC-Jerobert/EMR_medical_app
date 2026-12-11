// lib/features/inventory/presentation/edit_medicine_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../data/medicine_repository.dart';
import '../models/medicine.dart';
import 'symptom_chip_picker.dart';

class EditMedicineDialog extends ConsumerStatefulWidget {
  final Medicine medicine;

  const EditMedicineDialog({super.key, required this.medicine});

  @override
  ConsumerState<EditMedicineDialog> createState() => _EditMedicineDialogState();
}

class _EditMedicineDialogState extends ConsumerState<EditMedicineDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _brandController;
  late TextEditingController _genericController;

  late String _category;
  late String _unitType;
  late List<String> _selectedSymptoms;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _brandController = TextEditingController(text: widget.medicine.brandName);
    _genericController =
        TextEditingController(text: widget.medicine.genericName);
    _category = widget.medicine.category;
    _unitType = widget.medicine.unitType;
    _selectedSymptoms = List.from(widget.medicine.symptoms);
  }

  @override
  void dispose() {
    _brandController.dispose();
    _genericController.dispose();
    super.dispose();
  }

  Future<void> _handleUpdate() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await ref.read(medicineRepositoryProvider).updateMedicine(
            medicineId: widget.medicine.id,
            brandName: _brandController.text.trim(),
            genericName: _genericController.text.trim(),
            category: _category,
            unitType: _unitType,
            symptoms: _selectedSymptoms,
          );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Medicine catalog item updated!'),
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
    final categories = ref.watch(medicineRepositoryProvider).categories;
    final units = ref.watch(medicineRepositoryProvider).units;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.bgSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const FaIcon(FontAwesomeIcons.penToSquare,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: 10),
                          Text("Edit Medicine: ${widget.medicine.brandName}",
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.of(context).pop()),
                    ],
                  ),
                  const Divider(height: 24, color: AppColors.border),

                  // Brand & Generic
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _brandController,
                          decoration:
                              const InputDecoration(labelText: "Brand Name *"),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? "Required" : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _genericController,
                          decoration: const InputDecoration(
                              labelText: "Generic Chemical Name *"),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? "Required" : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Category & Packaging Unit
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          value: categories.contains(_category)
                              ? _category
                              : (categories.isNotEmpty
                                  ? categories.first
                                  : null),
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: "Category *"),
                          items: categories
                              .map((c) => DropdownMenuItem(
                                  value: c,
                                  child:
                                      Text(c, overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) => setState(() => _category = v!),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          value: units.contains(_unitType)
                              ? _unitType
                              : (units.isNotEmpty ? units.first : null),
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: "Packaging Unit *"),
                          items: units
                              .map((u) => DropdownMenuItem(
                                  value: u,
                                  child:
                                      Text(u, overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) => setState(() => _unitType = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Symptoms Tag/Chip Picker
                  const Text(
                    "Semantic Search Symptoms (Controlled Vocabulary)",
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 6),
                  SymptomChipPicker(
                    selectedSymptoms: _selectedSymptoms,
                    onChanged: (updated) =>
                        setState(() => _selectedSymptoms = updated),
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
                        onPressed: _isSaving ? null : _handleUpdate,
                        child: _isSaving
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Text("Save Changes"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
