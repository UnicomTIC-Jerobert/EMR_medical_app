// lib/features/billing/presentation/financials_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../models/billing_models.dart';
import 'billing_providers.dart';

class FinancialsView extends ConsumerStatefulWidget {
  const FinancialsView({super.key});

  @override
  ConsumerState<FinancialsView> createState() => _FinancialsViewState();
}

class _FinancialsViewState extends ConsumerState<FinancialsView> {
  String _selectedDate = DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final summariesAsync = ref.watch(dailyIncomeSummaryProvider);
    final invoicesForDateAsync =
        ref.watch(selectedDateInvoicesProvider(_selectedDate));

    return ListView(
      children: [
        // Status Header Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  FaIcon(FontAwesomeIcons.fileInvoiceDollar,
                      color: AppColors.success, size: 20),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Financial Ledger & Daily Collections",
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        "Audit-proof revenue tracking and historical daily closures",
                        style: TextStyle(
                            fontSize: 12.5, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text("Refresh Ledger"),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
                onPressed: () {
                  ref.invalidate(dailyIncomeSummaryProvider);
                  ref.invalidate(selectedDateInvoicesProvider(_selectedDate));
                },
              ),
            ],
          ),
        ),

        // KPI Cards Row
        summariesAsync.when(
          data: (summaries) {
            final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
            final todaySummary = summaries.firstWhere(
              (s) => s.invoiceDate == todayStr,
              orElse: () => DailyIncomeSummary(
                invoiceDate: todayStr,
                totalInvoices: 0,
                totalConsultationRevenue: 0,
                totalProceduresRevenue: 0,
                totalDiscounts: 0,
                totalRevenue: 0,
                cashRevenue: 0,
                cardRevenue: 0,
                onlineRevenue: 0,
              ),
            );

            return Row(
              children: [
                _buildKpiCard(
                    "Today's Total Revenue",
                    "\$${todaySummary.totalRevenue.toStringAsFixed(2)}",
                    FontAwesomeIcons.dollarSign,
                    AppColors.success),
                const SizedBox(width: 14),
                _buildKpiCard(
                    "Patients Billed",
                    "${todaySummary.totalInvoices}",
                    FontAwesomeIcons.users,
                    AppColors.primary),
                const SizedBox(width: 14),
                _buildKpiCard(
                    "Cash Collected",
                    "\$${todaySummary.cashRevenue.toStringAsFixed(2)}",
                    FontAwesomeIcons.moneyBillWave,
                    const Color(0xFF059669)),
                const SizedBox(width: 14),
                _buildKpiCard(
                    "Card / Digital",
                    "\$${(todaySummary.cardRevenue + todaySummary.onlineRevenue).toStringAsFixed(2)}",
                    FontAwesomeIcons.creditCard,
                    const Color(0xFFD97706)),
              ],
            );
          },
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error loading KPIs: $e',
              style: const TextStyle(color: Colors.red)),
        ),

        const SizedBox(height: 20),

        // Split Layout: 30-Day Closures (Left) vs Invoice Details (Right)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left: History List
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Daily Closures (Past 30 Days)",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 12),
                    summariesAsync.when(
                      data: (list) {
                        if (list.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(
                                child: Text("No financial records yet.")),
                          );
                        }
                        return ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: list.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, color: AppColors.border),
                          itemBuilder: (context, idx) {
                            final item = list[idx];
                            final isSelected =
                                item.invoiceDate == _selectedDate;

                            return ListTile(
                              selected: isSelected,
                              selectedTileColor: const Color(0xFFF1F5F9),
                              dense: true,
                              title: Text(item.invoiceDate,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                              subtitle: Text(
                                "${item.totalInvoices} visit(s) • Cash: \$${item.cashRevenue.toInt()} • Digital: \$${(item.cardRevenue + item.onlineRevenue).toInt()}",
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.textMuted),
                              ),
                              trailing: Text(
                                "\$${item.totalRevenue.toStringAsFixed(2)}",
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppColors.success),
                              ),
                              onTap: () => setState(
                                  () => _selectedDate = item.invoiceDate),
                            );
                          },
                        );
                      },
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Text('Error: $e'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 16),

            // Right: Invoice Drilldown
            Expanded(
              flex: 6,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Invoices for $_selectedDate",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                        IconButton(
                          icon: const Icon(Icons.refresh, size: 16),
                          onPressed: () => ref.invalidate(
                              selectedDateInvoicesProvider(_selectedDate)),
                        ),
                      ],
                    ),
                    const Divider(height: 16, color: AppColors.border),
                    invoicesForDateAsync.when(
                      data: (invoices) {
                        if (invoices.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.all(30),
                            child: Center(
                              child: Text("No invoices recorded on this date.",
                                  style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 13)),
                            ),
                          );
                        }
                        return ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: invoices.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, idx) {
                            final inv = invoices[idx];
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text("${inv.id} • ${inv.patientName}",
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13)),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE2E8F0),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(inv.paymentMethod,
                                            style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.textLight)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    "Consultation: \$${inv.baseConsultationFee.toStringAsFixed(2)}${inv.items.isNotEmpty ? ' | Services: ' + inv.items.map((i) => '${i.serviceName} (\$${i.unitPrice})').join(', ') : ''}",
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        inv.discountAmount > 0
                                            ? "Discount: -\$${inv.discountAmount.toStringAsFixed(2)}"
                                            : "No discount",
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: inv.discountAmount > 0
                                                ? Colors.red
                                                : AppColors.textLight),
                                      ),
                                      Text(
                                        "Total: \$${inv.grandTotal.toStringAsFixed(2)}",
                                        style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.success),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Text('Error: $e'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKpiCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: FaIcon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.textMuted)),
                const SizedBox(height: 3),
                Text(value,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
