import 'package:flutter/material.dart';
import 'services/language_service.dart';

class FilterSearch extends StatefulWidget {
  final double? initialMinPrice;
  final double? initialMaxPrice;
  final String initialSortBy;
  final Color themeColor;
  final Function(double? minPrice, double? maxPrice, String sortBy) onApply;

  const FilterSearch({
    super.key,
    this.initialMinPrice,
    this.initialMaxPrice,
    required this.initialSortBy,
    required this.themeColor,
    required this.onApply,
  });

  @override
  State<FilterSearch> createState() => _FilterSearchState();
}

class _FilterSearchState extends State<FilterSearch> {
  late TextEditingController _minCtrl;
  late TextEditingController _maxCtrl;
  late String _sortBy;

  @override
  void initState() {
    super.initState();
    _minCtrl = TextEditingController(
      text: widget.initialMinPrice != null
          ? widget.initialMinPrice?.toInt().toString()
          : '',
    );
    _maxCtrl = TextEditingController(
      text: widget.initialMaxPrice != null
          ? widget.initialMaxPrice?.toInt().toString()
          : '',
    );
    _sortBy = widget.initialSortBy;
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  Widget _buildPriceInput(TextEditingController controller, String hint) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.grey.shade500,
            fontWeight: FontWeight.normal,
          ),
          prefixText: "Rp ",
          prefixStyle: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.translate('filter_and_sort'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          Text(
            AppLocalizations.translate('price_range_rp'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildPriceInput(_minCtrl, AppLocalizations.translate('minimum'))),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  "-",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
              Expanded(child: _buildPriceInput(_maxCtrl, AppLocalizations.translate('maximum'))),
            ],
          ),
          const SizedBox(height: 24),

          Text(
            AppLocalizations.translate('sort_by'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: ['latest', 'price_lowest', 'price_highest'].map((
              sortOption,
            ) {
              bool isSelected = _sortBy == sortOption;
              return ChoiceChip(
                label: Text(
                  AppLocalizations.translate(sortOption),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: isSelected ? Colors.white : Colors.black87,
                  ),
                ),
                selected: isSelected,
                selectedColor: widget.themeColor,
                backgroundColor: Colors.grey.shade100,
                showCheckmark: false,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Colors.transparent),
                ),
                onSelected: (val) {
                  setState(() => _sortBy = sortOption);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 32),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    widget.onApply(null, null, 'latest');
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child: Text(
                    AppLocalizations.translate('reset'),
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    double? finalMin = _minCtrl.text.isNotEmpty
                        ? double.tryParse(_minCtrl.text)
                        : null;
                    double? finalMax = _maxCtrl.text.isNotEmpty
                        ? double.tryParse(_maxCtrl.text)
                        : null;

                    widget.onApply(finalMin, finalMax, _sortBy);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.themeColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    AppLocalizations.translate('apply_filter'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
