// lib/features/inventory/presentation/batch_history_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../data/medicine_repository.dart';
import '../models/medicine.dart';
import '../models/medicine_batch.dart';

class BatchHistoryDialog extends ConsumerStatefulWidget {
  final Medicine medicine;

  const BatchHistoryDialog({super.key, required this.medicine});

  @override
  ConsumerState<BatchHistoryDialog> createState() => _BatchHistoryDialogState();
}

class _BatchHistoryDialogState extends ConsumerState<BatchHistoryDialog> {
  List<MedicineBatch> _batches = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBatches();
  }

  Future<void> _loadBatches() async {
    setState(() => _isLoading = true);
    final history = await ref
        .read(medicineRepositoryProvider)
        .getBatchesForMedicine(widget.medicine.id);
    if (mounted) {
      setState(() {
        _batches = history;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.bgSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780, maxHeight: 600),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const FaIcon(FontAwesomeIcons.clockRotateLeft,
                          size: 16, color: AppColors.primary),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              "Batch & Pricing History: ${widget.medicine.brandName}",
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          Text(
                              "${widget.medicine.genericName} • Total Stock: ${widget.medicine.totalStock} units",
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
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : _batches.isEmpty
                        ? const Center(
                            child: Text("No batches found for this medicine.",
                                style: TextStyle(color: AppColors.textMuted)))
                        : ListView.separated(
                            itemCount: _batches.length,
                            separatorBuilder: (_, __) => const Divider(
                                height: 1, color: AppColors.border),
                            itemBuilder: (context, index) {
                              final batch = _batches[index];
                              final receivedFormatted =
                                  DateFormat('dd MMM yyyy')
                                      .format(batch.receivedDate);
                              final expiryFormatted = DateFormat('dd MMM yyyy')
                                  .format(batch.expiryDate);

                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10.0),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(batch.batchNumber,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13)),
                                          Text("Received: $receivedFormatted",
                                              style: const TextStyle(
                                                  fontSize: 11,
                                                  color: AppColors.textMuted)),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                          "${batch.quantityRemaining} / ${batch.quantityReceived} units",
                                          style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600)),
                                    ),
                                    // Prices updated to LKR
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                              "Cost: LKR ${batch.costPrice.toStringAsFixed(2)}",
                                              style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppColors.textMuted)),
                                          Text(
                                              "Sell: LKR ${batch.sellingPrice.toStringAsFixed(2)}",
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: batch.isExpired
                                                  ? AppColors.dangerBg
                                                  : batch.isExpiringSoon
                                                      ? AppColors.warningBg
                                                      : AppColors.successBg,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              batch.isExpired
                                                  ? "Expired ($expiryFormatted)"
                                                  : "Exp: $expiryFormatted",
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: batch.isExpired
                                                    ? AppColors.danger
                                                    : batch.isExpiringSoon
                                                        ? AppColors.warning
                                                        : AppColors.success,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text("Close")),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
