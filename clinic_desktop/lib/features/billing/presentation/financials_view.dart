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
  // Normalize date to strip hours/minutes for exact day matching
  late DateTime _selectedDateTime;
  late String _selectedDate;

  final _currencyFormat =
      NumberFormat.currency(symbol: 'LKR ', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDateTime = DateTime(now.year, now.month, now.day);
    _selectedDate = DateFormat('yyyy-MM-dd').format(_selectedDateTime);
  }

  void _onDateChanged(DateTime newDate) {
    setState(() {
      _selectedDateTime = DateTime(newDate.year, newDate.month, newDate.day);
      _selectedDate = DateFormat('yyyy-MM-dd').format(_selectedDateTime);
    });
  }

  void _jumpToToday() {
    final now = DateTime.now();
    _onDateChanged(DateTime(now.year, now.month, now.day));
  }

  @override
  Widget build(BuildContext context) {
    final invoicesForDateAsync =
        ref.watch(selectedDateInvoicesProvider(_selectedDate));

    final formattedSelectedDate =
        DateFormat('EEEE, dd MMMM yyyy').format(_selectedDateTime);

    return ListView(
      children: [
        // 1. DYNAMIC KPI CARDS: Dynamically recalculated based on selected date
        invoicesForDateAsync.when(
          data: (invoices) {
            final double totalRevenue =
                invoices.fold(0.0, (acc, item) => acc + item.grandTotal);
            final int billedPatients = invoices.length;
            final double cashRevenue = invoices
                .where((i) => i.paymentMethod == 'Cash')
                .fold(0.0, (acc, item) => acc + item.grandTotal);
            final double digitalRevenue = invoices
                .where((i) => i.paymentMethod != 'Cash')
                .fold(0.0, (acc, item) => acc + item.grandTotal);

            return Row(
              children: [
                _buildKpiCard(
                  "Total Collections ($formattedSelectedDate)",
                  _currencyFormat.format(totalRevenue),
                  FontAwesomeIcons.moneyBillWave,
                  AppColors.success,
                ),
                const SizedBox(width: 14),
                _buildKpiCard(
                  "Patients Billed",
                  "$billedPatients Visit(s)",
                  FontAwesomeIcons.users,
                  AppColors.primary,
                ),
                const SizedBox(width: 14),
                _buildKpiCard(
                  "Cash Collected",
                  _currencyFormat.format(cashRevenue),
                  FontAwesomeIcons.wallet,
                  const Color(0xFF059669),
                ),
                const SizedBox(width: 14),
                _buildKpiCard(
                  "Card / Digital Transfer",
                  _currencyFormat.format(digitalRevenue),
                  FontAwesomeIcons.creditCard,
                  const Color(0xFFD97706),
                ),
              ],
            );
          },
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error calculating totals: $e',
              style: const TextStyle(color: Colors.red)),
        ),

        const SizedBox(height: 20),

        // 2. SPLIT LAYOUT: Calendar View (Left) vs Invoices Drilldown (Right)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // LEFT COLUMN: Interactive Calendar with High-Contrast Black Circle
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x0A000000),
                        blurRadius: 4,
                        offset: Offset(0, 2))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Calendar Header with Jump to Today & Refresh Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            FaIcon(FontAwesomeIcons.calendarCheck,
                                size: 14, color: AppColors.primary),
                            SizedBox(width: 8),
                            Text(
                              "Select Date",
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            ElevatedButton.icon(
                              icon: const Icon(Icons.today, size: 13),
                              label: const Text("Today"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F172A),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                textStyle: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold),
                              ),
                              onPressed: _jumpToToday,
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              icon: const Icon(Icons.refresh, size: 16),
                              tooltip: "Refresh Ledger",
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () {
                                ref.invalidate(dailyIncomeSummaryProvider);
                                ref.invalidate(selectedDateInvoicesProvider(
                                    _selectedDate));
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 6),

                    // Material 3 Custom Theme for Solid Black Selection
                    Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: Colors.black,
                          onPrimary: Colors.white,
                          surface: Colors.white,
                          onSurface: AppColors.textMain,
                        ),
                        datePickerTheme: DatePickerThemeData(
                          backgroundColor: Colors.white,
                          headerForegroundColor: const Color(0xFF0F172A),
                          // 1. Solid Black background circle when selected
                          dayBackgroundColor:
                              WidgetStateProperty.resolveWith<Color?>(
                            (states) {
                              if (states.contains(WidgetState.selected)) {
                                return Colors.black;
                              }
                              return null;
                            },
                          ),
                          // 2. Pure White number text when selected
                          dayForegroundColor:
                              WidgetStateProperty.resolveWith<Color?>(
                            (states) {
                              if (states.contains(WidgetState.selected)) {
                                return Colors.white;
                              }
                              if (states.contains(WidgetState.disabled)) {
                                return Colors.grey.shade300;
                              }
                              return AppColors.textMain;
                            },
                          ),
                          // 3. Highlight for Today
                          todayBackgroundColor:
                              WidgetStateProperty.resolveWith<Color?>(
                            (states) {
                              if (states.contains(WidgetState.selected)) {
                                return Colors.black;
                              }
                              return Colors.transparent;
                            },
                          ),
                          todayForegroundColor:
                              WidgetStateProperty.resolveWith<Color?>(
                            (states) {
                              if (states.contains(WidgetState.selected)) {
                                return Colors.white;
                              }
                              return Colors.black;
                            },
                          ),
                          todayBorder:
                              const BorderSide(color: Colors.black, width: 1.5),
                        ),
                      ),
                      child: CalendarDatePicker(
                        // Key forces complete widget rebuild and highlight sync
                        key: ValueKey(_selectedDate),
                        initialDate: _selectedDateTime,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        onDateChanged: _onDateChanged,
                      ),
                    ),

                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 12),

                    // Active Selection Badge
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "AUDITING DATE:",
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textLight),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formattedSelectedDate,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 16),

            // RIGHT COLUMN: Invoice Drilldown for the Selected Date
            Expanded(
              flex: 6,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x0A000000),
                        blurRadius: 4,
                        offset: Offset(0, 2))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const FaIcon(FontAwesomeIcons.receipt,
                                size: 14, color: AppColors.primary),
                            const SizedBox(width: 10),
                            Text(
                              "Invoices for $_selectedDate",
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ],
                        ),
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
                          return Padding(
                            padding: const EdgeInsets.all(40),
                            child: Center(
                              child: Column(
                                children: [
                                  FaIcon(FontAwesomeIcons.folderOpen,
                                      size: 36, color: Colors.grey.shade300),
                                  const SizedBox(height: 12),
                                  Text(
                                    "No invoices recorded on $_selectedDate.",
                                    style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 13),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    "Pick another date from the calendar to view its financial records.",
                                    style: TextStyle(
                                        color: AppColors.textLight,
                                        fontSize: 11.5),
                                  ),
                                ],
                              ),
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
                            final timeFormatted = inv.createdAt.isNotEmpty
                                ? DateFormat('hh:mm a')
                                    .format(DateTime.parse(inv.createdAt))
                                : '';

                            return Container(
                              padding: const EdgeInsets.all(14),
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
                                      Row(
                                        children: [
                                          Text(
                                            inv.id,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                                color: AppColors.primary),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            "• ${inv.patientName}",
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          if (timeFormatted.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  right: 8.0),
                                              child: Text(
                                                timeFormatted,
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    color: AppColors.textLight),
                                              ),
                                            ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: inv.paymentMethod == 'Cash'
                                                  ? const Color(0xFFDCFCE7)
                                                  : const Color(0xFFE0E7FF),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              inv.paymentMethod.toUpperCase(),
                                              style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: inv.paymentMethod ==
                                                          'Cash'
                                                      ? const Color(0xFF15803D)
                                                      : const Color(
                                                          0xFF4338CA)),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "Consultation: ${_currencyFormat.format(inv.baseConsultationFee)}${inv.items.isNotEmpty ? ' | Extra: ' + inv.items.map((i) => '${i.serviceName} (${_currencyFormat.format(i.unitPrice)})').join(', ') : ''}",
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        inv.discountAmount > 0
                                            ? "Discount: -${_currencyFormat.format(inv.discountAmount)}"
                                            : "No discount",
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: inv.discountAmount > 0
                                                ? Colors.red
                                                : AppColors.textLight),
                                      ),
                                      Text(
                                        "Total: ${_currencyFormat.format(inv.grandTotal)}",
                                        style: const TextStyle(
                                            fontSize: 14.5,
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMuted)),
                  const SizedBox(height: 4),
                  Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16.5, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
