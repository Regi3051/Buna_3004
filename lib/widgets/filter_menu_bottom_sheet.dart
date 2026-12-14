import 'package:flutter/material.dart';

import '../providers/filter_provider.dart';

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
  late BeverageTypeFilter _selectedType = widget.initialTypeFilter;
  late TemperatureFilter _selectedTemperature = widget.initialTemperatureFilter;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final sectionStyle = textTheme.titleMedium?.copyWith(
      color: colorScheme.onSurface,
      fontWeight: FontWeight.w600,
    );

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
            Text('Jenis Minuman', style: sectionStyle),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in const [
                  (Key('filter_type_all'), 'Semua', BeverageTypeFilter.all),
                  (Key('filter_type_coffee'), 'Kopi', BeverageTypeFilter.coffee),
                  (
                    Key('filter_type_non_coffee'),
                    'Non-Kopi',
                    BeverageTypeFilter.nonCoffee,
                  ),
                ])
                  _buildChip(
                    key: item.$1,
                    label: item.$2,
                    selected: _selectedType == item.$3,
                    onSelected: () => setState(() => _selectedType = item.$3),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Suhu Penyajian', style: sectionStyle),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in const [
                  (Key('filter_temp_all'), 'Semua', TemperatureFilter.all),
                  (Key('filter_temp_hot'), 'Panas', TemperatureFilter.hot),
                  (Key('filter_temp_cold'), 'Dingin', TemperatureFilter.cold),
                ])
                  _buildChip(
                    key: item.$1,
                    label: item.$2,
                    selected: _selectedTemperature == item.$3,
                    onSelected: () =>
                        setState(() => _selectedTemperature = item.$3),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('filter_reset_button'),
                    onPressed: () => setState(() {
                      _selectedType = BeverageTypeFilter.all;
                      _selectedTemperature = TemperatureFilter.all;
                    }),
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
                    onPressed: () {
                      widget.onApply(_selectedType, _selectedTemperature);
                      Navigator.of(context).pop();
                    },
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

  Widget _buildChip({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: selected,
      selectedColor: colorScheme.primary,
      backgroundColor: theme.scaffoldBackgroundColor,
      checkmarkColor: colorScheme.onPrimary,
      labelStyle: TextStyle(
        color: selected ? colorScheme.onPrimary : colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: selected
            ? colorScheme.primary
            : colorScheme.tertiary.withValues(alpha: 0.45),
      ),
      onSelected: (_) => onSelected(),
    );
  }
}
