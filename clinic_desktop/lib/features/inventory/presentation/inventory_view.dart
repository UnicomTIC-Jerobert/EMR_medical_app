// lib/features/inventory/presentation/inventory_view.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../data/medicine_repository.dart';
import '../models/medicine.dart';
import 'medicine_form_dialog.dart'; // <--- UNIFIED DIALOG
import 'manage_masters_dialog.dart';
import 'receive_batch_dialog.dart';
import 'batch_history_dialog.dart';

class InventoryView extends ConsumerStatefulWidget {
  const InventoryView({super.key});

  @override
  ConsumerState<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends ConsumerState<InventoryView> {
  final _searchController = TextEditingController();
  String _selectedCategory = 'ALL';
  int _viewMode = 0; // 0 = By Medicine (Catalog), 1 = By Batch (Expiry Alert)

  List<Map<String, dynamic>> _expiringBatches = [];
  bool _isLoadingBatches = false;

  @override
  void initState() {
    super.initState();
    _loadExpiringBatches();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadExpiringBatches() async {
    setState(() => _isLoadingBatches = true);
    final batches =
        await ref.read(medicineRepositoryProvider).getExpiringBatches();
    if (mounted) {
      setState(() {
        _expiringBatches = batches;
        _isLoadingBatches = false;
      });
    }
  }

  Future<void> _confirmDeleteMedicine(Medicine med) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            FaIcon(FontAwesomeIcons.triangleExclamation,
                size: 16, color: AppColors.danger),
            SizedBox(width: 8),
            Text("Delete Medicine?",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          "Are you sure you want to delete '${med.brandName}' (${med.genericName})?\n\nThis will be blocked if this medicine has ever been prescribed to a patient.",
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Confirm Delete"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref.read(medicineRepositoryProvider).deleteMedicine(med.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Medicine '${med.brandName}' deleted."),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } on DioException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  e.response?.data['detail'] ?? "Cannot delete this medicine."),
              backgroundColor: AppColors.danger,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final medRepo = ref.watch(medicineRepositoryProvider);
    final allMeds = medRepo.medicines;
    final categories = medRepo.categories;

    final totalUnits = allMeds.fold<int>(0, (sum, m) => sum + m.totalStock);
    final lowStockCount =
        allMeds.where((m) => m.totalStock <= 20 && m.totalStock > 0).length;
    final expiringSoonCount =
        _expiringBatches.where((b) => b['status'] == 'EXPIRING_SOON').length;

    final query = _searchController.text.trim().toLowerCase();

    // Filter Medicines
    final filteredMeds = allMeds.where((m) {
      final matchesSearch = query.isEmpty ||
          m.brandName.toLowerCase().contains(query) ||
          m.genericName.toLowerCase().contains(query) ||
          m.symptoms.any((s) => s.contains(query));

      final matchesCategory =
          _selectedCategory == 'ALL' || m.category == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();

    // Filter Batches
    final filteredBatches = _expiringBatches.where((b) {
      final batchNo = (b['batchNumber'] as String).toLowerCase();
      final brand = (b['brandName'] as String).toLowerCase();
      final generic = (b['genericName'] as String).toLowerCase();
      final cat = b['category'] as String;

      final matchesSearch = query.isEmpty ||
          batchNo.contains(query) ||
          brand.contains(query) ||
          generic.contains(query);
      final matchesCategory =
          _selectedCategory == 'ALL' || cat == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();

    return ListView(
      children: [
        // 1. KPI Cards
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                label: "Total Units in Stock",
                value: totalUnits.toString(),
                icon: FontAwesomeIcons.boxesStacked,
                iconColor: AppColors.primary,
                bgColor: AppColors.primaryLight,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildKpiCard(
                label: "Low Stock Items (≤ 20)",
                value: lowStockCount.toString(),
                icon: FontAwesomeIcons.triangleExclamation,
                iconColor: AppColors.warning,
                bgColor: AppColors.warningBg,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildKpiCard(
                label: "Batches Expiring Soon (≤ 60d)",
                value: expiringSoonCount.toString(),
                icon: FontAwesomeIcons.clockRotateLeft,
                iconColor: AppColors.danger,
                bgColor: AppColors.dangerBg,
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // 2. Responsive Controls Section (Two-Tier Layout)
        Column(
          children: [
            // Tier A: Mode Switcher & Primary Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Mode Switcher Pill
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      _buildViewTab(
                          0, "By Medicine (Catalog)", FontAwesomeIcons.pills),
                      _buildViewTab(1, "By Batch (Expiry Alert)",
                          FontAwesomeIcons.triangleExclamation),
                    ],
                  ),
                ),

                // Action Buttons
                Row(
                  children: [
                    if (_viewMode == 1) ...[
                      OutlinedButton.icon(
                        icon: const Icon(Icons.refresh, size: 15),
                        label: const Text("Refresh Expiry"),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          textStyle: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        onPressed: _loadExpiringBatches,
                      ),
                      const SizedBox(width: 8),
                    ],
                    OutlinedButton.icon(
                      icon: const FaIcon(FontAwesomeIcons.sliders, size: 12),
                      label: const Text("Manage Masters"),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        textStyle: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (_) => const ManageMastersDialog(),
                        );
                      },
                    ),
                    const SizedBox(width: 8),

                    // UNIFIED ADD MEDICINE BUTTON
                    ElevatedButton.icon(
                      icon: const FaIcon(FontAwesomeIcons.plus, size: 12),
                      label: const Text("Add New Medicine"),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        textStyle: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () async {
                        await showDialog(
                          context: context,
                          builder: (context) => const MedicineFormDialog(),
                        );
                        _loadExpiringBatches();
                      },
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Tier B: Search & Category Filter Bar
            Row(
              children: [
                Expanded(
                  flex: 4,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: _viewMode == 0
                          ? "Search brand name, generic chemical, symptom..."
                          : "Search batch number, brand, or generic...",
                      prefixIcon: const Icon(Icons.search,
                          size: 18, color: AppColors.textMuted),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 220,
                  child: DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    decoration: const InputDecoration(),
                    items: [
                      const DropdownMenuItem(
                          value: 'ALL', child: Text('All Categories')),
                      ...categories.map((c) => DropdownMenuItem(
                          value: c,
                          child: Text(c, overflow: TextOverflow.ellipsis))),
                    ],
                    onChanged: (v) => setState(() => _selectedCategory = v!),
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 16),

        // 3. Table Display
        _viewMode == 0
            ? _buildMedicineCatalogTable(filteredMeds)
            : _buildBatchExpiryTable(filteredBatches),
      ],
    );
  }

  // ==========================================
  // VIEW MODE 0: MEDICINE CATALOG TABLE
  // ==========================================
  Widget _buildMedicineCatalogTable(List<Medicine> filteredMeds) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: const Row(
              children: [
                Expanded(
                    flex: 3,
                    child:
                        Text("Brand Name & Symptoms", style: _tblHeaderStyle)),
                Expanded(
                    flex: 3,
                    child: Text("Generic Formulation", style: _tblHeaderStyle)),
                Expanded(
                    flex: 2, child: Text("Category", style: _tblHeaderStyle)),
                Expanded(
                    flex: 2,
                    child: Text("Total Available", style: _tblHeaderStyle)),
                Expanded(
                    flex: 2,
                    child: Text("Active Price (LKR)", style: _tblHeaderStyle)),
                SizedBox(
                    width: 230,
                    child: Text("Actions",
                        textAlign: TextAlign.right, style: _tblHeaderStyle)),
              ],
            ),
          ),
          if (filteredMeds.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40.0),
              child: Center(
                  child: Text("No medicines match your filter.",
                      style: TextStyle(color: AppColors.textMuted))),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredMeds.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: AppColors.border),
              itemBuilder: (context, index) {
                final med = filteredMeds[index];
                final isOutOfStock = med.totalStock == 0;
                final isLowStock = med.totalStock <= 20;

                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(med.brandName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5)),
                            const SizedBox(height: 2),
                            Wrap(
                              spacing: 4,
                              children: med.symptoms
                                  .take(3)
                                  .map<Widget>((s) => Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 5, vertical: 1),
                                        decoration: BoxDecoration(
                                            color: const Color(0xFFF1F5F9),
                                            borderRadius:
                                                BorderRadius.circular(3)),
                                        child: Text(s,
                                            style: const TextStyle(
                                                fontSize: 10,
                                                color: Color(0xFF475569))),
                                      ))
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(med.genericName,
                            style: const TextStyle(
                                color: AppColors.textMuted, fontSize: 13)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4)),
                          child: Text(med.category,
                              style: const TextStyle(fontSize: 11.5),
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isOutOfStock
                                    ? AppColors.dangerBg
                                    : isLowStock
                                        ? AppColors.warningBg
                                        : AppColors.successBg,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                "${med.totalStock} ${med.unitType}",
                                style: TextStyle(
                                  color: isOutOfStock
                                      ? AppColors.danger
                                      : isLowStock
                                          ? AppColors.warning
                                          : AppColors.success,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: med.activeSellingPrice > 0
                            ? Text(
                                "LKR ${med.activeSellingPrice.toStringAsFixed(2)}",
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w600))
                            : const Text("No active batch",
                                style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textLight)),
                      ),
                      SizedBox(
                        width: 230,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            // UNIFIED EDIT BUTTON (opens MedicineFormDialog in EDIT mode)
                            IconButton(
                              icon: const FaIcon(FontAwesomeIcons.penToSquare,
                                  size: 12, color: AppColors.primary),
                              tooltip: "Edit Medicine",
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (_) =>
                                      MedicineFormDialog(medicine: med),
                                );
                              },
                            ),
                            ElevatedButton.icon(
                              icon:
                                  const FaIcon(FontAwesomeIcons.plus, size: 9),
                              label: const Text("Inward"),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                textStyle: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                              onPressed: () async {
                                await showDialog(
                                  context: context,
                                  builder: (_) =>
                                      ReceiveBatchDialog(medicine: med),
                                );
                                _loadExpiringBatches();
                              },
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              icon: const FaIcon(
                                  FontAwesomeIcons.clockRotateLeft,
                                  size: 12,
                                  color: AppColors.textMuted),
                              tooltip: "Batch History",
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (_) =>
                                      BatchHistoryDialog(medicine: med),
                                );
                              },
                            ),
                            IconButton(
                              icon: const FaIcon(FontAwesomeIcons.trashCan,
                                  size: 12, color: AppColors.danger),
                              tooltip: "Delete Medicine",
                              onPressed: () => _confirmDeleteMedicine(med),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // ==========================================
  // VIEW MODE 1: BATCH EXPIRY TRACKER TABLE
  // ==========================================
  Widget _buildBatchExpiryTable(List<Map<String, dynamic>> batches) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: const Row(
              children: [
                Expanded(
                    flex: 3,
                    child: Text("Batch / Lot Number", style: _tblHeaderStyle)),
                Expanded(
                    flex: 4,
                    child: Text("Medicine Brand & Generic",
                        style: _tblHeaderStyle)),
                Expanded(
                    flex: 2,
                    child: Text("Remaining Units", style: _tblHeaderStyle)),
                Expanded(
                    flex: 2,
                    child: Text("Sell Price (LKR)", style: _tblHeaderStyle)),
                Expanded(
                    flex: 3,
                    child: Text("Expiry Date", style: _tblHeaderStyle)),
                SizedBox(
                    width: 160,
                    child: Text("Status & Countdown",
                        textAlign: TextAlign.right, style: _tblHeaderStyle)),
              ],
            ),
          ),
          if (_isLoadingBatches)
            const Padding(
              padding: EdgeInsets.all(40.0),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (batches.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40.0),
              child: Center(
                  child: Text("No batches found.",
                      style: TextStyle(color: AppColors.textMuted))),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: batches.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: AppColors.border),
              itemBuilder: (context, index) {
                final batch = batches[index];
                final daysLeft = batch['daysLeft'] as int;
                final status = batch['status'] as String;

                final isExpired = status == 'EXPIRED';
                final isExpiringSoon = status == 'EXPIRING_SOON';

                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(batch['batchNumber'],
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 13)),
                            Text(
                                "Received: ${batch['receivedDate'].toString().split('T')[0]}",
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(batch['brandName'],
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5)),
                            Text(batch['genericName'],
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          "${batch['quantityRemaining']} / ${batch['quantityReceived']}",
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 12.5),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                            "LKR ${batch['sellingPrice'].toStringAsFixed(2)}",
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          batch['expiryDate'],
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: isExpired
                                ? AppColors.danger
                                : AppColors.textMain,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 160,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isExpired
                                  ? AppColors.dangerBg
                                  : isExpiringSoon
                                      ? AppColors.warningBg
                                      : AppColors.successBg,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: isExpired
                                    ? const Color(0xFFFECACA)
                                    : isExpiringSoon
                                        ? const Color(0xFFFDE68A)
                                        : const Color(0xFFA7F3D0),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FaIcon(
                                  isExpired
                                      ? FontAwesomeIcons.ban
                                      : isExpiringSoon
                                          ? FontAwesomeIcons.triangleExclamation
                                          : FontAwesomeIcons.circleCheck,
                                  size: 10,
                                  color: isExpired
                                      ? AppColors.danger
                                      : isExpiringSoon
                                          ? AppColors.warning
                                          : AppColors.success,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  isExpired
                                      ? "Expired (${daysLeft.abs()}d ago)"
                                      : isExpiringSoon
                                          ? "$daysLeft days left"
                                          : "$daysLeft days left",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isExpired
                                        ? AppColors.danger
                                        : isExpiringSoon
                                            ? AppColors.warning
                                            : AppColors.success,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildViewTab(int mode, String label, IconData icon) {
    final isSelected = _viewMode == mode;
    return InkWell(
      onTap: () {
        setState(() => _viewMode = mode);
        if (mode == 1) _loadExpiringBatches();
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelected
              ? const [BoxShadow(color: Color(0x1A000000), blurRadius: 3)]
              : null,
        ),
        child: Row(
          children: [
            FaIcon(icon,
                size: 12,
                color: isSelected ? AppColors.primary : AppColors.textMuted),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const TextStyle _tblHeaderStyle = TextStyle(
      fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted);

  Widget _buildKpiCard({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted)),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain)),
            ],
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: bgColor, borderRadius: BorderRadius.circular(8)),
            child: Center(child: FaIcon(icon, size: 18, color: iconColor)),
          ),
        ],
      ),
    );
  }
}
