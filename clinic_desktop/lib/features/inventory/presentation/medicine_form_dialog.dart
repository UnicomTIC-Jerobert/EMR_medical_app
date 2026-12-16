// lib/features/inventory/presentation/medicine_form_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../data/medicine_repository.dart';
import '../models/medicine.dart';
import 'symptom_chip_picker.dart';

class MedicineFormDialog extends ConsumerStatefulWidget {
  /// If [medicine] is provided, this dialog operates in EDIT mode.
  /// If [medicine] is null, it operates in CREATE / ADD mode.
  final Medicine? medicine;

  const MedicineFormDialog({super.key, this.medicine});

  bool get isEditing => medicine != null;

  @override
  ConsumerState<MedicineFormDialog> createState() => _MedicineFormDialogState();
}

class _MedicineFormDialogState extends ConsumerState<MedicineFormDialog> {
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
    final medRepo = ref.read(medicineRepositoryProvider);

    _brandController =
        TextEditingController(text: widget.medicine?.brandName ?? '');
    _genericController =
        TextEditingController(text: widget.medicine?.genericName ?? '');

    // Default or prefilled category
    if (widget.medicine != null) {
      _category = widget.medicine!.category;
    } else {
      _category = medRepo.categories.isNotEmpty
          ? medRepo.categories.first
          : 'Antibiotic';
    }

    // Default or prefilled packaging unit
    if (widget.medicine != null) {
      _unitType = widget.medicine!.unitType;
    } else {
      _unitType = medRepo.units.isNotEmpty ? medRepo.units.first : 'Tablets';
    }

    _selectedSymptoms =
        widget.medicine != null ? List.from(widget.medicine!.symptoms) : [];
  }

  @override
  void dispose() {
    _brandController.dispose();
    _genericController.dispose();
    super.dispose();
  }

  Future<void> _promptNewCategory() async {
    final textCtrl = TextEditingController();
    final newCat = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Add New Category",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: "Category Name",
            hintText: "e.g. Ophthalmology, Dermatology",
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, textCtrl.text.trim()),
            child: const Text("Add"),
          ),
        ],
      ),
    );

    if (newCat != null && newCat.isNotEmpty) {
      await ref.read(medicineRepositoryProvider).addCategory(newCat);
      setState(() => _category = newCat);
    }
  }

  Future<void> _promptNewUnit() async {
    final textCtrl = TextEditingController();
    final newUnit = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Add Packaging Unit",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: "Unit / Packaging Name",
            hintText: "e.g. Inhalers, Strips, Packs",
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, textCtrl.text.trim()),
            child: const Text("Add"),
          ),
        ],
      ),
    );

    if (newUnit != null && newUnit.isNotEmpty) {
      await ref.read(medicineRepositoryProvider).addUnit(newUnit);
      setState(() => _unitType = newUnit);
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      if (widget.isEditing) {
        // UPDATE Operation
        await ref.read(medicineRepositoryProvider).updateMedicine(
              medicineId: widget.medicine!.id,
              brandName: _brandController.text.trim(),
              genericName: _genericController.text.trim(),
              category: _category,
              unitType: _unitType,
              symptoms: _selectedSymptoms,
            );

        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  "Medicine '${_brandController.text.trim()}' updated successfully!"),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } else {
        // CREATE / ADD Operation
        await ref.read(medicineRepositoryProvider).createMedicine(
              brandName: _brandController.text.trim(),
              genericName: _genericController.text.trim(),
              category: _category,
              unitType: _unitType,
              symptoms: _selectedSymptoms,
            );

        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  "Medicine '${_brandController.text.trim()}' added to catalog!"),
              backgroundColor: AppColors.success,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error saving medicine: $e"),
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
    final categories = ref.watch(medicineRepositoryProvider).categories;
    final units = ref.watch(medicineRepositoryProvider).units;

    final dialogTitle = widget.isEditing
        ? "Edit Medicine: ${widget.medicine!.brandName}"
        : "Add New Medicine to Catalog";

    final submitButtonText =
        widget.isEditing ? "Save Changes" : "Save Medicine";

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
                  // Dialog Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          FaIcon(
                            widget.isEditing
                                ? FontAwesomeIcons.penToSquare
                                : FontAwesomeIcons.circlePlus,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            dialogTitle,
                            style: const TextStyle(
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

                  // Brand & Generic Chemical Name
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _brandController,
                          decoration: const InputDecoration(
                            labelText: "Brand Name *",
                            hintText: "e.g. Zithromax 500",
                          ),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? "Required" : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _genericController,
                          decoration: const InputDecoration(
                            labelText: "Generic Chemical *",
                            hintText: "e.g. Azithromycin",
                          ),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? "Required" : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Category & Packaging Unit Dropdowns
                  Row(
                    children: [
                      // Category Dropdown with "+ Add New"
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
                          items: [
                            ...categories.map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(c,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13)))),
                            const DropdownMenuItem(
                              value: '__ADD_NEW__',
                              child: Row(
                                children: [
                                  Icon(Icons.add,
                                      size: 14, color: AppColors.primary),
                                  SizedBox(width: 4),
                                  Text("+ Add New Category...",
                                      style: TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.5)),
                                ],
                              ),
                            ),
                          ],
                          onChanged: (v) {
                            if (v == '__ADD_NEW__') {
                              _promptNewCategory();
                            } else if (v != null) {
                              setState(() => _category = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Packaging Unit Dropdown with "+ New Unit"
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          value: units.contains(_unitType)
                              ? _unitType
                              : (units.isNotEmpty ? units.first : null),
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: "Packaging / Unit *"),
                          items: [
                            ...units.map((u) => DropdownMenuItem(
                                value: u,
                                child: Text(u,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13)))),
                            const DropdownMenuItem(
                              value: '__ADD_NEW_UNIT__',
                              child: Row(
                                children: [
                                  Icon(Icons.add,
                                      size: 14, color: AppColors.primary),
                                  SizedBox(width: 4),
                                  Text("+ New Unit...",
                                      style: TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.5)),
                                ],
                              ),
                            ),
                          ],
                          onChanged: (v) {
                            if (v == '__ADD_NEW_UNIT__') {
                              _promptNewUnit();
                            } else if (v != null) {
                              setState(() => _unitType = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Semantic Search Symptoms Picker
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
                  const SizedBox(height: 4),
                  const Text(
                    "Doctors typing any of these symptoms will immediately match this medicine in the consultation table.",
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),

                  const SizedBox(height: 24),

                  // Actions
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text("Cancel"),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _isSaving ? null : _handleSave,
                        child: _isSaving
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : Text(submitButtonText),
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
