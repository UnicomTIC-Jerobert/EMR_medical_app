// lib/features/billing/presentation/checkout_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../data/billing_repository.dart';
import '../models/billing_models.dart';
import 'billing_providers.dart';
import '../../queue/models/queue_item.dart';
import '../../queue/presentation/queue_providers.dart';

class CheckoutDialog extends ConsumerStatefulWidget {
  final QueueItem queueItem;
  final List<InvoiceItem> preloadedServices;

  const CheckoutDialog({
    super.key,
    required this.queueItem,
    this.preloadedServices = const [],
  });

  @override
  ConsumerState<CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends ConsumerState<CheckoutDialog> {
  final _baseFeeController = TextEditingController(text: '20.00');
  final _discountController = TextEditingController(text: '0.00');

  double _baseFee = 20.0;
  bool _feeLoaded = false;
  late List<InvoiceItem> _items;
  double _discount = 0.0;
  String _paymentMethod = 'Cash';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.preloadedServices);
  }

  @override
  void dispose() {
    _baseFeeController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  double get subtotal =>
      _baseFee + _items.fold(0.0, (acc, item) => acc + item.total);
  double get grandTotal =>
      (subtotal - _discount) < 0 ? 0.0 : (subtotal - _discount);

  void _addService(BillableService srv) {
    setState(() {
      _items.add(InvoiceItem(
        serviceId: srv.id,
        serviceName: srv.name,
        unitPrice: srv.standardPrice,
        quantity: 1,
      ));
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
    });
  }

  Future<void> _submitInvoice() async {
    setState(() => _isSubmitting = true);
    try {
      final repo = ref.read(billingRepositoryProvider);
      final result = await repo.createInvoice(
        queueId: widget.queueItem.id,
        visitId: widget.queueItem.visitId ?? 'VISIT-DIRECT',
        patientId: widget.queueItem.patientId,
        patientName: widget.queueItem.patientName,
        baseFee: _baseFee,
        items: _items,
        discount: _discount,
        paymentMethod: _paymentMethod,
      );

      ref.invalidate(todayQueueProvider);
      ref.invalidate(dailyIncomeSummaryProvider);

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Collected \$${result['grand_total'].toStringAsFixed(2)} (${result['payment_method']}) for ${widget.queueItem.patientName}! [${result['invoice_id']}]",
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment collection failed: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final feeAsync = ref.watch(activeFeeProvider);
    final servicesAsync = ref.watch(billableServicesProvider);

    if (!_feeLoaded) {
      feeAsync.whenData((fee) {
        setState(() {
          _baseFee = fee;
          _baseFeeController.text = fee.toStringAsFixed(2);
          _feeLoaded = true;
        });
      });
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 760,
        height: 660,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFDCFCE7)),
                      ),
                      child: const FaIcon(FontAwesomeIcons.fileInvoiceDollar,
                          color: AppColors.success, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Collect Payment & Complete Visit",
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          "Token #${widget.queueItem.tokenNumber} • ${widget.queueItem.patientName} (${widget.queueItem.patientGender}, ${widget.queueItem.age} yrs)",
                          style: const TextStyle(
                              fontSize: 12.5, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),

            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 16),

            // Content Canvas
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left: Invoice Itemization
                  Expanded(
                    flex: 3,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Bill Breakdown",
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          const SizedBox(height: 10),

                          // Editable Base Consultation Package Fee
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.medical_services_outlined,
                                    size: 18, color: AppColors.primary),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Consultation Package",
                                        style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        "Doctor visit & routine dispensary drugs",
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text("\$",
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(width: 4),
                                SizedBox(
                                  width: 75,
                                  height: 34,
                                  child: TextField(
                                    controller: _baseFeeController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    textAlign: TextAlign.right,
                                    decoration: const InputDecoration(
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 6),
                                      border: OutlineInputBorder(),
                                    ),
                                    onChanged: (val) {
                                      setState(() {
                                        _baseFee = double.tryParse(val) ?? 0.0;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Additional Procedures & Consumables
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Procedures & Consumables:",
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textMuted),
                              ),
                              if (_items.isNotEmpty)
                                Text(
                                  "${_items.length} item(s)",
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),

                          Expanded(
                            child: _items.isEmpty
                                ? Center(
                                    child: Text(
                                      "No extra procedures ordered.\nPick from right catalog if needed.",
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade400),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: _items.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 6),
                                    itemBuilder: (context, idx) {
                                      final item = _items[idx];
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                              color: AppColors.border),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.serviceName,
                                                style: const TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight:
                                                        FontWeight.w500),
                                              ),
                                            ),
                                            Text(
                                              "\$${item.unitPrice.toStringAsFixed(2)}",
                                              style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600),
                                            ),
                                            const SizedBox(width: 8),
                                            InkWell(
                                              onTap: () => _removeItem(idx),
                                              child: const Icon(
                                                  Icons.remove_circle_outline,
                                                  size: 16,
                                                  color: Colors.red),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Right: Add Procedures & Totals
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Add Procedure / Supply",
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        servicesAsync.when(
                          data: (services) => Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: services.map((s) {
                              return ActionChip(
                                avatar: const Icon(Icons.add, size: 14),
                                label: Text(
                                  "${s.name} (\$${s.standardPrice.toStringAsFixed(2)})",
                                  style: const TextStyle(fontSize: 11),
                                ),
                                onPressed: () => _addService(s),
                              );
                            }).toList(),
                          ),
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text('Error: $e',
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.red)),
                        ),
                        const Spacer(),

                        // Discount Row
                        Row(
                          children: [
                            const Text("Discount (\$):",
                                style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500)),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 80,
                              height: 34,
                              child: TextField(
                                controller: _discountController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 6),
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (val) {
                                  setState(() {
                                    _discount = double.tryParse(val) ?? 0.0;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Payment Method
                        const Text("Payment Method:",
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Row(
                          children: ['Cash', 'Card', 'Online'].map((method) {
                            final isSelected = _paymentMethod == method;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(
                                  method,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                selected: isSelected,
                                selectedColor: AppColors.primary,
                                onSelected: (_) =>
                                    setState(() => _paymentMethod = method),
                              ),
                            );
                          }).toList(),
                        ),
                        const Divider(height: 24, color: AppColors.border),

                        // Totals Summary
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Subtotal:",
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.textMuted)),
                            Text("\$${subtotal.toStringAsFixed(2)}",
                                style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                        if (_discount > 0) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("Discount:",
                                  style: TextStyle(
                                      fontSize: 13, color: Colors.red)),
                              Text("-\$${_discount.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Total Payable:",
                                style: TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.bold)),
                            Text(
                              "\$${grandTotal.toStringAsFixed(2)}",
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 16),

            // Dialog Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed:
                      _isSubmitting ? null : () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const FaIcon(FontAwesomeIcons.circleCheck, size: 13),
                  label: Text(
                      "Collect \$${grandTotal.toStringAsFixed(2)} & Dispense"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                  ),
                  onPressed: _isSubmitting ? null : _submitInvoice,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
