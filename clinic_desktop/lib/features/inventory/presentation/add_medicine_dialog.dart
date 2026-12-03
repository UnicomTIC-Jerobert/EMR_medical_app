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
  final _stockController = TextEditingController(text: '100');
  final _priceController = TextEditingController(text: '10.0');
  List<String> _selectedSymptoms = [];

  String _category = 'Antibiotic';

  @override
  void dispose() {
    _brandController.dispose();
    _genericController.dispose();
    _stockController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _handleSave() {
    if (!_formKey.currentState!.validate()) return;

    ref.read(medicineRepositoryProvider).createMedicine(
          brandName: _brandController.text.trim(),
          genericName: _genericController.text.trim(),
          category: _category,
          stockQty: int.tryParse(_stockController.text) ?? 50,
          unitPrice: double.tryParse(_priceController.text) ?? 5.0,
          symptoms: _selectedSymptoms,
        );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('New medicine added to inventory!'),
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
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 680),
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
                            "Add Medicine to Inventory",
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
                            labelText: "Generic Chemical Name *",
                            hintText: "e.g. Azithromycin",
                          ),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? "Required" : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Category (flex: 3) & Numbers (flex: 2 each) with isExpanded: true
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          value: _category,
                          isExpanded:
                              true, // <-- Prevents horizontal text overflow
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
                                    child: Text(
                                      c,
                                      style: const TextStyle(fontSize: 13),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (v) => setState(() => _category = v!),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _stockController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: "Initial Stock"),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _priceController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration:
                              const InputDecoration(labelText: "Price (\$)"),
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
                      color: AppColors.textMuted,
                    ),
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
                        child: const Text("Save to Inventory"),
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
