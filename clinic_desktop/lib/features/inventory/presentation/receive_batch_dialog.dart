// lib/features/inventory/presentation/receive_batch_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../data/medicine_repository.dart';
import '../models/medicine.dart';

class ReceiveBatchDialog extends ConsumerStatefulWidget {
  final Medicine medicine;

  const ReceiveBatchDialog({super.key, required this.medicine});

  @override
  ConsumerState<ReceiveBatchDialog> createState() => _ReceiveBatchDialogState();
}

class _ReceiveBatchDialogState extends ConsumerState<ReceiveBatchDialog> {
  final _formKey = GlobalKey<FormState>();
  final _batchNumberCtrl = TextEditingController(
      text:
          'LOT-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}');
  final _quantityCtrl = TextEditingController(text: '100');
  final _costPriceCtrl = TextEditingController(text: '50.0');
  final _sellingPriceCtrl = TextEditingController(text: '85.0');
  final _expiryDateCtrl = TextEditingController(
    text: DateTime.now()
        .add(const Duration(days: 540))
        .toIso8601String()
        .split('T')[0],
  );

  bool _isSaving = false;

  @override
  void dispose() {
    _batchNumberCtrl.dispose();
    _quantityCtrl.dispose();
    _costPriceCtrl.dispose();
    _sellingPriceCtrl.dispose();
    _expiryDateCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await ref.read(medicineRepositoryProvider).receiveNewBatch(
            medicineId: widget.medicine.id,
            batchNumber: _batchNumberCtrl.text.trim(),
            quantity: int.tryParse(_quantityCtrl.text) ?? 50,
            costPrice: double.tryParse(_costPriceCtrl.text) ?? 50.0,
            sellingPrice: double.tryParse(_sellingPriceCtrl.text) ?? 85.0,
            expiryDate: _expiryDateCtrl.text.trim(),
          );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Inward batch recorded for ${widget.medicine.brandName}!'),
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
        constraints: const BoxConstraints(maxWidth: 520),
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
                    Row(
                      children: [
                        const FaIcon(FontAwesomeIcons.truckRampBox,
                            size: 16, color: AppColors.primary),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Inward Stock / New Batch",
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                            Text(
                                "${widget.medicine.brandName} (${widget.medicine.genericName})",
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.textMuted)),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.of(context).pop()),
                  ],
                ),
                const Divider(height: 24, color: AppColors.border),

                // Batch Number & Expiry Date
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _batchNumberCtrl,
                        decoration: const InputDecoration(
                            labelText: "Batch / Lot Number *",
                            hintText: "e.g. LOT-2025-09A"),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? "Required" : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _expiryDateCtrl,
                        decoration: const InputDecoration(
                            labelText: "Expiry Date (YYYY-MM-DD) *",
                            hintText: "2026-12-31"),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? "Required" : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Quantity, Cost Price, Selling Price (Updated to LKR)
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantityCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: "Quantity Received *"),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? "Required" : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _costPriceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: "Purchase Cost (LKR) *",
                            prefixText: "LKR "),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _sellingPriceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: "Selling Price (LKR) *",
                            prefixText: "LKR "),
                      ),
                    ),
                  ],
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
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text("Confirm Inward Batch"),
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
