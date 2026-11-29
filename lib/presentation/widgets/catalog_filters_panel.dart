import 'package:demo_mobile_shop/domain/entities/price_range.dart';
import 'package:demo_mobile_shop/domain/entities/product_filters.dart';
import 'package:material_ui/material_ui.dart';

class CatalogFiltersPanel extends StatefulWidget {
  final List<String> availableCategories;
  final ProductFilters currentFilters;
  final double minPossiblePrice;
  final double maxPossiblePrice;
  final ValueChanged<ProductFilters> onChanged;
  final VoidCallback onReset;

  const CatalogFiltersPanel({
    super.key,
    required this.availableCategories,
    required this.currentFilters,
    required this.minPossiblePrice,
    required this.maxPossiblePrice,
    required this.onChanged,
    required this.onReset,
  });

  @override
  State<CatalogFiltersPanel> createState() => _CatalogFiltersPanelState();
}

class _CatalogFiltersPanelState extends State<CatalogFiltersPanel> {
  RangeValues? _dragValues;

  RangeValues get _effectiveValues {
    if (_dragValues != null) return _dragValues!;
    return _filtersToValues(widget.currentFilters);
  }

  RangeValues _filtersToValues(ProductFilters filters) {
    final low = filters.priceRange.min ?? widget.minPossiblePrice;
    final high = filters.priceRange.max ?? widget.maxPossiblePrice;
    return RangeValues(low, high);
  }

  PriceRange _valuesToPriceRange(RangeValues v) {
    final isFullRange =
        (v.start - widget.minPossiblePrice).abs() < 0.01 &&
        (v.end - widget.maxPossiblePrice).abs() < 0.01;
    if (isFullRange) return const PriceRange();
    return PriceRange(min: v.start, max: v.end);
  }

  @override
  void didUpdateWidget(covariant CatalogFiltersPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentFilters != widget.currentFilters) {
      _dragValues = null;
    }
  }

  void _toggleCategory(String category, bool selected) {
    final newCategories = Set<String>.from(widget.currentFilters.categories);
    if (selected) {
      newCategories.add(category);
    } else {
      newCategories.remove(category);
    }
    widget.onChanged(
      widget.currentFilters.copyWith(categories: newCategories),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasRange = widget.minPossiblePrice < widget.maxPossiblePrice;

    return Container(
      color: theme.colorScheme.surfaceContainerLow,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.availableCategories.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: widget.availableCategories.map((category) {
                final selected =
                    widget.currentFilters.categories.contains(category);
                return FilterChip(
                  label: Text(category),
                  selected: selected,
                  onSelected: (value) => _toggleCategory(category, value),
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),

          if (hasRange) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Text('Цена', style: theme.textTheme.labelMedium),
                const SizedBox(width: 8),
                Text(
                  '\$${_effectiveValues.start.toStringAsFixed(0)} — '
                  '\$${_effectiveValues.end.toStringAsFixed(0)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                if (widget.currentFilters.isActive)
                  TextButton(
                    onPressed: widget.onReset,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Сбросить'),
                  ),
              ],
            ),
            RangeSlider(
              values: _effectiveValues,
              min: widget.minPossiblePrice,
              max: widget.maxPossiblePrice,
              onChanged: (values) {
                setState(() => _dragValues = values);
              },
              onChangeEnd: (values) {
                setState(() => _dragValues = null);
                widget.onChanged(
                  widget.currentFilters.copyWith(
                    priceRange: _valuesToPriceRange(values),
                  ),
                );
              },
            ),
          ] else if (widget.currentFilters.isActive) ...[
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: widget.onReset,
                child: const Text('Сбросить'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}