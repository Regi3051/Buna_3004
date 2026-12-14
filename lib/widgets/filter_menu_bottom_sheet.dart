import 'package:flutter/material.dart';

import '../providers/coffee_provider.dart';

/// Modal Bottom Sheet untuk mengatur dua kelompok filter menu secara bersamaan.
class FilterMenuBottomSheet extends StatefulWidget {
  const FilterMenuBottomSheet({
    super.key,
    required this.initialTypeFilter,
    required this.initialTemperatureFilter,
    required this.onApply,
  });

  final BeverageTypeFilter initialTypeFilter;
  final TemperatureFilter initialTemperatureFilter;
  final void Function(
    BeverageTypeFilter typeFilter,
    TemperatureFilter temperatureFilter,
  ) onApply;

  @override
  State<FilterMenuBottomSheet> createState() => _FilterMenuBottomSheetState();
}

class _FilterMenuBottomSheetState extends State<FilterMenuBottomSheet> {
  late BeverageTypeFilter _selectedType;
  late TemperatureFilter _selectedTemperature;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialTypeFilter;
    _selectedTemperature = widget.initialTemperatureFilter;
  }

  void _resetChoices() {
    setState(() {
      _selectedType = BeverageTypeFilter.all;
      _selectedTemperature = TemperatureFilter.all;
    });
  }

  void _applyAndClose() {
    widget.onApply(_selectedType, _selectedTemperature);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.tertiary.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Filter Menu',
              style: textTheme.headlineSmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),

            // Kelompok 1: Jenis Minuman
            Text(
              'Jenis Minuman',
              style: textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildTypeChip(
                  key: const Key('filter_type_all'),
                  label: 'Semua',
                  value: BeverageTypeFilter.all,
                ),
                _buildTypeChip(
                  key: const Key('filter_type_coffee'),
                  label: 'Kopi',
                  value: BeverageTypeFilter.coffee,
                ),
                _buildTypeChip(
                  key: const Key('filter_type_non_coffee'),
                  label: 'Non-Kopi',
                  value: BeverageTypeFilter.nonCoffee,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Kelompok 2: Suhu Penyajian
            Text(
              'Suhu Penyajian',
              style: textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildTemperatureChip(
                  key: const Key('filter_temp_all'),
                  label: 'Semua',
                  value: TemperatureFilter.all,
                ),
                _buildTemperatureChip(
                  key: const Key('filter_temp_hot'),
                  label: 'Panas',
                  value: TemperatureFilter.hot,
                ),
                _buildTemperatureChip(
                  key: const Key('filter_temp_cold'),
                  label: 'Dingin',
                  value: TemperatureFilter.cold,
                ),
              ],
            ),
            const SizedBox(height: 28),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('filter_reset_button'),
                    onPressed: _resetChoices,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.primary,
                      side: BorderSide(color: colorScheme.secondary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    key: const Key('filter_apply_button'),
                    onPressed: _applyAndClose,
                    child: const Text('Terapkan Filter'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeChip({
    required Key key,
    required String label,
    required BeverageTypeFilter value,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSelected = _selectedType == value;

    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: isSelected,
      selectedColor: colorScheme.primary,
      backgroundColor: theme.scaffoldBackgroundColor,
      checkmarkColor: colorScheme.onPrimary,
      labelStyle: TextStyle(
        color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: isSelected
            ? colorScheme.primary
            : colorScheme.tertiary.withValues(alpha: 0.45),
      ),
      onSelected: (_) {
        setState(() {
          _selectedType = value;
        });
      },
    );
  }

  Widget _buildTemperatureChip({
    required Key key,
    required String label,
    required TemperatureFilter value,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSelected = _selectedTemperature == value;

    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: isSelected,
      selectedColor: colorScheme.primary,
      backgroundColor: theme.scaffoldBackgroundColor,
      checkmarkColor: colorScheme.onPrimary,
      labelStyle: TextStyle(
        color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: isSelected
            ? colorScheme.primary
            : colorScheme.tertiary.withValues(alpha: 0.45),
      ),
      onSelected: (_) {
        setState(() {
          _selectedTemperature = value;
        });
      },
    );
  }
}
