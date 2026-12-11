// lib/features/inventory/presentation/manage_masters_dialog.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../data/medicine_repository.dart';

class ManageMastersDialog extends ConsumerStatefulWidget {
  const ManageMastersDialog({super.key});

  @override
  ConsumerState<ManageMastersDialog> createState() =>
      _ManageMastersDialogState();
}

class _ManageMastersDialogState extends ConsumerState<ManageMastersDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _promptRename(String currentName, bool isCategory) async {
    final textCtrl = TextEditingController(text: currentName);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Rename ${isCategory ? 'Category' : 'Packaging Unit'}",
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: "New Name"),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, textCtrl.text.trim()),
              child: const Text("Rename")),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && newName != currentName) {
      if (isCategory) {
        await ref
            .read(medicineRepositoryProvider)
            .renameCategory(currentName, newName);
      } else {
        await ref
            .read(medicineRepositoryProvider)
            .renameUnit(currentName, newName);
      }
    }
  }

  Future<void> _promptDelete(String name, bool isCategory) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Delete ${isCategory ? 'Category' : 'Unit'}?",
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: Text(
            "Are you sure you want to delete '$name'?\nThis will fail if medicines are currently assigned to it."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        if (isCategory) {
          await ref.read(medicineRepositoryProvider).deleteCategory(name);
        } else {
          await ref.read(medicineRepositoryProvider).deleteUnit(name);
        }
      } on DioException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  e.response?.data['detail'] ?? "Cannot delete while in use."),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(medicineRepositoryProvider).categories;
    final units = ref.watch(medicineRepositoryProvider).units;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.bgSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 600),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      FaIcon(FontAwesomeIcons.sliders,
                          size: 16, color: AppColors.primary),
                      SizedBox(width: 10),
                      Text("Manage Categories & Packaging Units",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(context).pop()),
                ],
              ),
              const SizedBox(height: 12),
              TabBar(
                controller: _tabController,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textMuted,
                indicatorColor: AppColors.primary,
                tabs: const [
                  Tab(text: "Categories"),
                  Tab(text: "Packaging Units"),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // Categories Tab
                    _buildList(categories, true),
                    // Units Tab
                    _buildList(units, false),
                  ],
                ),
              ),
              const SizedBox(height: 12),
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

  Widget _buildList(List<String> items, bool isCategory) {
    if (items.isEmpty) {
      return const Center(
          child: Text("No items recorded.",
              style: TextStyle(color: AppColors.textMuted)));
    }

    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: AppColors.border),
      itemBuilder: (context, index) {
        final item = items[index];
        return ListTile(
          dense: true,
          title: Text(item,
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const FaIcon(FontAwesomeIcons.penToSquare,
                    size: 13, color: AppColors.textMuted),
                onPressed: () => _promptRename(item, isCategory),
                tooltip: "Rename",
              ),
              IconButton(
                icon: const FaIcon(FontAwesomeIcons.trashCan,
                    size: 13, color: AppColors.danger),
                onPressed: () => _promptDelete(item, isCategory),
                tooltip: "Delete",
              ),
            ],
          ),
        );
      },
    );
  }
}
