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

  void _handleSave() {
    if (!_formKey.currentState!.validate()) return;

    ref.read(medicineRepositoryProvider).createMedicine(
          brandName: _brandController.text.trim(),
          genericName: _genericController.text.trim(),
          category: _category,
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
        content: Text('Medicine and initial stock batch recorded!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.bgSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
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
                          Text(
                            "Add Medicine & Initial Batch",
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

                  // Category & Batch Number
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          value: _category,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: "Category"),
                          items: [
                            'Antibiotic',
                            'Antipyretic / Analgesic',
                            'Antacid / PPI',
                            'Antihistamine',
                            'Antihypertensive',
                            'Antidiabetic',
                            'Vitamin / Supplement',
                          ]
                              .map((c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c,
                                        style: const TextStyle(fontSize: 13),
                                        overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (v) => setState(() => _category = v!),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _batchController,
                          decoration: const InputDecoration(
                              labelText: "Initial Batch No *"),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? "Required" : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Quantity, Cost Price, Selling Price & Expiry
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _stockController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: "Units Inward"),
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

                  // Footer Actions
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text("Cancel"),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _handleSave,
                        child: const Text("Save Medicine & Batch"),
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
