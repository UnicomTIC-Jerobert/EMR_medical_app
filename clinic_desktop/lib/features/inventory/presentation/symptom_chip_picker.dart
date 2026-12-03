import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../data/medicine_repository.dart';

class SymptomChipPicker extends ConsumerStatefulWidget {
  final List<String> selectedSymptoms;
  final ValueChanged<List<String>> onChanged;

  const SymptomChipPicker({
    super.key,
    required this.selectedSymptoms,
    required this.onChanged,
  });

  @override
  ConsumerState<SymptomChipPicker> createState() => _SymptomChipPickerState();
}

class _SymptomChipPickerState extends ConsumerState<SymptomChipPicker> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  void _addSymptom(String raw) {
    final clean = raw.trim().toLowerCase();
    if (clean.isEmpty) return;

    if (!widget.selectedSymptoms.contains(clean)) {
      final updated = [...widget.selectedSymptoms, clean];
      widget.onChanged(updated);
    }

    _textController.clear();
    _focusNode.requestFocus();
  }

  void _removeSymptom(String symptom) {
    final updated = widget.selectedSymptoms.where((s) => s != symptom).toList();
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final masterSymptoms = ref.watch(medicineRepositoryProvider).masterSymptoms;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Chip Display
        if (widget.selectedSymptoms.isNotEmpty) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: widget.selectedSymptoms.map((symptom) {
              return Chip(
                label: Text(
                  symptom,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary),
                ),
                backgroundColor: AppColors.primaryLight,
                deleteIcon:
                    const Icon(Icons.close, size: 14, color: AppColors.primary),
                onDeleted: () => _removeSymptom(symptom),
                side: const BorderSide(color: Color(0xFFBFDBFE)),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
        ],

        // 2. Autocomplete Input from Master Symptoms
        RawAutocomplete<String>(
          textEditingController: _textController,
          focusNode: _focusNode,
          optionsBuilder: (TextEditingValue textVal) {
            final query = textVal.text.trim().toLowerCase();
            if (query.isEmpty) return const [];

            return masterSymptoms.where((s) =>
                s.toLowerCase().contains(query) &&
                !widget.selectedSymptoms.contains(s.toLowerCase()));
          },
          onSelected: (String selection) {
            _addSymptom(selection);
          },
          fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
            return TextField(
              controller: controller,
              focusNode: focusNode,
              onSubmitted: (val) => _addSymptom(val),
              decoration: InputDecoration(
                hintText: "Type symptom (e.g. fever, cough) and press Enter...",
                suffixIcon: IconButton(
                  icon:
                      const Icon(Icons.add, size: 18, color: AppColors.primary),
                  onPressed: () => _addSymptom(controller.text),
                ),
              ),
            );
          },
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  width: 450,
                  constraints: const BoxConstraints(maxHeight: 180),
                  decoration: BoxDecoration(
                    color: AppColors.bgSurface,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: options.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: AppColors.border),
                    itemBuilder: (context, index) {
                      final option = options.elementAt(index);
                      return ListTile(
                        dense: true,
                        title: Text(option,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w500)),
                        trailing: const Icon(Icons.north_west,
                            size: 12, color: AppColors.textMuted),
                        onTap: () => onSelected(option),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
