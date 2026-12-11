// lib/features/inventory/presentation/add_medicine_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../data/medicine_repository.dart';
import 'symptom_chip_picker.dart';

class AddMedicineDialog extends ConsumerStatefulWidget {
  const AddMedicineDialog({super.key});

  @override
  ConsumerState<AddMedicineDialog> createState() => _AddMedicineDialogState();
}

class _AddMedicineDialogState extends ConsumerState<AddMedicineDialog> {
  final _formKey = GlobalKey<FormState>();
  final _brandController = TextEditingController();
  final _genericController = TextEditingController();
  final _batchController =
      TextEditingController(text: 'LOT-${DateTime.now().year}-01');
  final _stockController = TextEditingController(text: '100');
  final _costPriceController = TextEditingController(text: '5.0');
  final _sellingPriceController = TextEditingController(text: '8.5');
  final _expiryController = TextEditingController(
    text: DateTime.now()
        .add(const Duration(days: 365))
        .toIso8601String()
        .split('T')[0],
  );

  List<String> _selectedSymptoms = [];
  String _category = 'Antibiotic';
  String _unitType = 'Tablets';

  @override
  void initState() {
    super.initState();
    final categories = ref.read(medicineRepositoryProvider).categories;
    if (categories.isNotEmpty) {
      _category = categories.first;
    }
    final units = ref.read(medicineRepositoryProvider).units;
    if (units.isNotEmpty) {
      _unitType = units.first;
    }
  }

  @override
  void dispose() {
    _brandController.dispose();
    _genericController.dispose();
    _batchController.dispose();
    _stockController.dispose();
    _costPriceController.dispose();
    _sellingPriceController.dispose();
    _expiryController.dispose();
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
              labelText: "Category Name", hintText: "e.g. Ophthalmology"),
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
              hintText: "e.g. Inhalers, Strips, Packs"),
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

  void _handleSave() {
    if (!_formKey.currentState!.validate()) return;

    ref.read(medicineRepositoryProvider).createMedicine(
          brandName: _brandController.text.trim(),
          genericName: _genericController.text.trim(),
          category: _category,
          unitType: _unitType,
          symptoms: _selectedSymptoms,
          initialBatchNumber: _batchController.text.trim(),
          initialQuantity: int.tryParse(_stockController.text) ?? 100,
          costPrice: double.tryParse(_costPriceController.text) ?? 5.0,
          sellingPrice: double.tryParse(_sellingPriceController.text) ?? 8.5,
          expiryDate: _expiryController.text.trim(),
        );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Medicine and initial batch recorded!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(medicineRepositoryProvider).categories;
    final units = ref.watch(medicineRepositoryProvider).units;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.bgSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 760),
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
                      const Row(
                        children: [
                          FaIcon(FontAwesomeIcons.circlePlus,
                              size: 16, color: AppColors.primary),
                          SizedBox(width: 10),
                          Text("Add Medicine & Initial Batch",
                              style: TextStyle(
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
                          decoration: const InputDecoration(
                              labelText: "Brand Name *",
                              hintText: "e.g. Zithromax 500"),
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
                              hintText: "e.g. Azithromycin"),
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
                      // Dynamic Category with "+ Add Custom"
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

                      // Dynamic Packaging Unit with "+ Add Custom"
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
                      const SizedBox(width: 12),

                      // Initial Batch Number
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _batchController,
                          decoration: const InputDecoration(
                              labelText: "Batch Number *"),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? "Required" : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Quantity, Cost, Selling, Expiry
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _stockController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                              labelText: "Quantity ($_unitType)"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _costPriceController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: "Cost Price (\$)"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _sellingPriceController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: "Selling Price (\$)"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _expiryController,
                          decoration: const InputDecoration(
                              labelText: "Expiry (YYYY-MM-DD)"),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Controlled Symptom Tag/Chip Picker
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

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text("Cancel")),
                      const SizedBox(width: 10),
                      ElevatedButton(
                          onPressed: _handleSave,
                          child: const Text("Save Medicine & Batch")),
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
