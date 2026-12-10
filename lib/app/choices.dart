import 'package:material_ui/material_ui.dart';

/// One choice out of a few, as chips.
class Choices<T> extends StatelessWidget {
  const Choices({
    required this.labels,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final Map<T, String> labels;
  final T selected;
  final void Function(T value) onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final MapEntry(key: value, value: label) in labels.entries)
          ChoiceChip(
            label: Text(label),
            selected: selected == value,
            onSelected: (_) => onSelected(value),
          ),
      ],
    );
  }
}
