import 'package:flutter/material.dart';

/// Standard checked menu with labels that can wrap on a narrow phone.
class ChoiceMenu extends StatelessWidget {
  const ChoiceMenu({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });
  final String label;
  final List<String> options;
  final int selected;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<int>(
    enabled: onSelected != null,
    tooltip: label,
    itemBuilder: (_) => [
      for (final (i, text) in options.indexed)
        CheckedPopupMenuItem(
          value: i,
          checked: i == selected,
          child: Text(text),
        ),
    ],
    onSelected: onSelected,
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        enabled: onSelected != null,
        suffixIcon: const Icon(Icons.expand_more),
      ),
      child: Text(selected < 0 ? '—' : options[selected]),
    ),
  );
}
