// lib/features/billing/presentation/pricing_services_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../data/billing_repository.dart';
import '../models/billing_models.dart';
import 'billing_providers.dart';

class PricingServicesView extends ConsumerStatefulWidget {
  const PricingServicesView({super.key});

  @override
  ConsumerState<PricingServicesView> createState() =>
      _PricingServicesViewState();
}

class _PricingServicesViewState extends ConsumerState<PricingServicesView> {
  final _currencyFormat =
      NumberFormat.currency(symbol: 'LKR ', decimalDigits: 2);

  String _formatDate(String? isoStr) {
    if (isoStr == null || isoStr.isEmpty) return 'Present';
    try {
      final dt = DateTime.parse(isoStr);
      return DateFormat('yyyy-MM-dd hh:mm a').format(dt);
    } catch (_) {
      return isoStr;
    }
  }

  // ==========================================
  // REVISION HISTORY DIALOG: CONSULTATION FEE
  // ==========================================
  void _showConsultationFeeHistoryDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            FaIcon(FontAwesomeIcons.clockRotateLeft,
                size: 16, color: AppColors.primary),
            SizedBox(width: 10),
            Text("Consultation Fee Revision History"),
          ],
        ),
        content: SizedBox(
          width: 550,
          height: 380,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future:
                ref.read(billingRepositoryProvider).getConsultationFeeHistory(),
            builder: (ctx, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text("Error: ${snapshot.error}"));
              }
              final history = snapshot.data ?? [];
              if (history.isEmpty) {
                return const Center(
                    child: Text("No historical records found."));
              }

              return ListView.separated(
                itemCount: history.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: AppColors.border),
                itemBuilder: (ctx, idx) {
                  final row = history[idx];
                  final bool isActive = row['effective_to'] == null;
                  final double fee = (row['fee_amount'] as num).toDouble();
                  final String reason =
                      row['reason_for_change'] ?? 'Standard update';

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  _currencyFormat.format(fee),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: isActive
                                        ? AppColors.success
                                        : AppColors.textMain,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? AppColors.successBg
                                        : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    isActive ? "ACTIVE RATE" : "ARCHIVED",
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: isActive
                                          ? AppColors.success
                                          : AppColors.textLight,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text("Reason: $reason",
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.textMuted)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text("From: ${_formatDate(row['effective_from'])}",
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.textMuted)),
                            Text("To: ${_formatDate(row['effective_to'])}",
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.textLight)),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Close")),
        ],
      ),
    );
  }

  // ==========================================
  // REVISION HISTORY DIALOG: BILLABLE SERVICE
  // ==========================================
  void _showServiceRateHistoryDialog(
      BuildContext context, BillableService service) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const FaIcon(FontAwesomeIcons.clockRotateLeft,
                size: 16, color: AppColors.primary),
            const SizedBox(width: 10),
            Text("Price History: ${service.name}"),
          ],
        ),
        content: SizedBox(
          width: 520,
          height: 360,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: ref
                .read(billingRepositoryProvider)
                .getServiceRateHistory(service.id),
            builder: (ctx, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text("Error: ${snapshot.error}"));
              }
              final history = snapshot.data ?? [];
              if (history.isEmpty) {
                return const Center(
                    child: Text("No historical revisions found."));
              }

              return ListView.separated(
                itemCount: history.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: AppColors.border),
                itemBuilder: (ctx, idx) {
                  final row = history[idx];
                  final bool isActive = row['effective_to'] == null;
                  final double price =
                      (row['standard_price'] as num).toDouble();

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(
                              _currencyFormat.format(price),
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                color: isActive
                                    ? AppColors.success
                                    : AppColors.textMain,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? AppColors.successBg
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                isActive ? "ACTIVE" : "EXPIRED",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isActive
                                      ? AppColors.success
                                      : AppColors.textLight,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text("From: ${_formatDate(row['effective_from'])}",
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.textMuted)),
                            Text("To: ${_formatDate(row['effective_to'])}",
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.textLight)),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Close")),
        ],
      ),
    );
  }

  // ==========================================
  // REVISE CONSULTATION FEE FORM
  // ==========================================
  void _showFeeRevisionDialog(BuildContext context, double currentFee) {
    final feeController =
        TextEditingController(text: currentFee.toStringAsFixed(2));
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Revise Base Consultation Package Fee"),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "This uses append-only rate scheduling. All historical invoices retain their original prices, and only new visits will bill at this updated rate.",
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: feeController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: "New Fee Amount (LKR)",
                  prefixText: "LKR ",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: "Reason for Rate Revision",
                  hintText: "e.g., Annual management revision 2026",
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            child: const Text("Apply Rate Revision"),
            onPressed: () async {
              final newFee = double.tryParse(feeController.text);
              if (newFee != null && reasonController.text.trim().isNotEmpty) {
                await ref.read(billingRepositoryProvider).updateConsultationFee(
                      newFee,
                      reasonController.text.trim(),
                    );
                ref.invalidate(activeFeeProvider);
                if (mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          "Base package revised to ${_currencyFormat.format(newFee)}"),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  // ==========================================
  // ADD SERVICE FORM
  // ==========================================
  void _showAddServiceDialog(BuildContext context) {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    String category = 'Procedure';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text("Add New Billable Service / Supply"),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(
                    labelText: "Service Code",
                    hintText: "e.g., SRV-ECG, SRV-SUTURE",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: "Service / Supply Name",
                    hintText: "e.g., ECG 12-Lead Test",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(
                    labelText: "Category",
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'Procedure', child: Text('Procedure')),
                    DropdownMenuItem(
                        value: 'Consumable', child: Text('Consumable')),
                    DropdownMenuItem(
                        value: 'Diagnostic', child: Text('Diagnostic')),
                  ],
                  onChanged: (val) => setDlgState(() => category = val!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: "Standard Price (LKR)",
                    prefixText: "LKR ",
                    hintText: "e.g., 1500.00",
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancel")),
            ElevatedButton(
              child: const Text("Save Service"),
              onPressed: () async {
                final price = double.tryParse(priceCtrl.text);
                if (codeCtrl.text.isNotEmpty &&
                    nameCtrl.text.isNotEmpty &&
                    price != null) {
                  await ref
                      .read(billingRepositoryProvider)
                      .createBillableService(
                        codeCtrl.text.trim(),
                        nameCtrl.text.trim(),
                        category,
                        price,
                      );
                  ref.invalidate(billableServicesProvider);
                  if (mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            "Service '${nameCtrl.text}' registered successfully!"),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // REVISE SERVICE RATE FORM
  // ==========================================
  void _showUpdateRateDialog(BuildContext context, BillableService service) {
    final priceCtrl =
        TextEditingController(text: service.standardPrice.toStringAsFixed(2));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Revise Price: ${service.name}"),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Updating this rate uses append-only versioning. Past invoices and patient visit receipts remain 100% frozen.",
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: priceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: "New Standard Price (LKR)",
                  prefixText: "LKR ",
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            child: const Text("Apply New Rate"),
            onPressed: () async {
              final newPrice = double.tryParse(priceCtrl.text);
              if (newPrice != null) {
                await ref.read(billingRepositoryProvider).updateServiceRate(
                      service.id,
                      newPrice,
                    );
                ref.invalidate(billableServicesProvider);
                if (mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          "Price for '${service.name}' updated to ${_currencyFormat.format(newPrice)}"),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeFeeAsync = ref.watch(activeFeeProvider);
    final servicesAsync = ref.watch(billableServicesProvider);

    return ListView(
      children: [
        // 1. DEFAULT CONSULTATION PACKAGE FEE CARD
        activeFeeAsync.when(
          data: (fee) => Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFDCFCE7)),
                      ),
                      child: const FaIcon(FontAwesomeIcons.stethoscope,
                          color: AppColors.success, size: 22),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Default Consultation Package Fee",
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          "Covers standard doctor consultation and standard routine dispensary medications",
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      _currencyFormat.format(fee),
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary),
                    ),
                    const SizedBox(width: 16),
                    OutlinedButton.icon(
                      icon: const FaIcon(FontAwesomeIcons.clockRotateLeft,
                          size: 12),
                      label: const Text("Revision History"),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
                      onPressed: () =>
                          _showConsultationFeeHistoryDialog(context),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.edit, size: 14),
                      label: const Text("Revise Base Fee"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                      ),
                      onPressed: () => _showFeeRevisionDialog(context, fee),
                    ),
                  ],
                ),
              ],
            ),
          ),
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text("Failed to load active fee: $e",
              style: const TextStyle(color: Colors.red)),
        ),

        // 2. MERGED MASTER BILLABLE SERVICES & CONSUMABLES SECTION
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Merged Header: Title & Direct Action Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Active Billable Procedures & Consumables Catalog",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        "These items appear as add-on chips in the doctor's workstation and at the pharmacy checkout counter.",
                        style:
                            TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text("Add New Service / Supply"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                    ),
                    onPressed: () => _showAddServiceDialog(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 10),

              // Catalog List
              servicesAsync.when(
                data: (services) {
                  if (services.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(
                          child: Text(
                              "No services created yet. Click 'Add New Service' above.")),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: services.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: AppColors.border),
                    itemBuilder: (context, idx) {
                      final srv = services[idx];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Text(srv.serviceCode,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11)),
                                ),
                                const SizedBox(width: 14),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(srv.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14)),
                                    const SizedBox(height: 2),
                                    Text("Category: ${srv.category}",
                                        style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textMuted)),
                                  ],
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Text(
                                  _currencyFormat.format(srv.standardPrice),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15.5,
                                      color: AppColors.success),
                                ),
                                const SizedBox(width: 16),
                                OutlinedButton.icon(
                                  icon: const FaIcon(
                                      FontAwesomeIcons.clockRotateLeft,
                                      size: 11),
                                  label: const Text("History"),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 7),
                                    textStyle: const TextStyle(fontSize: 11.5),
                                  ),
                                  onPressed: () =>
                                      _showServiceRateHistoryDialog(
                                          context, srv),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  icon: const Icon(Icons.edit, size: 13),
                                  label: const Text("Revise Price"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0F172A),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 7),
                                    textStyle: const TextStyle(fontSize: 11.5),
                                  ),
                                  onPressed: () =>
                                      _showUpdateRateDialog(context, srv),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) =>
                    Center(child: Text("Failed to load services: $e")),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
