import 'package:flutter/material.dart';

class GiftMenu extends StatelessWidget {
  const GiftMenu({
    super.key,
    required this.selectedId,
    required this.selection,
    required this.groups,
    required this.onSelected,
  });
  final String selectedId, selection;
  final List<(String, Map<String, String>)> groups;
  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    enabled: onSelected != null,
    onSelected: onSelected,
    itemBuilder: (_) => [
      for (final (name, items) in groups)
        if (items.isNotEmpty) ...[
          if (name.isNotEmpty)
            PopupMenuItem(
              enabled: false,
              child: Semantics(header: true, child: Text(name)),
            ),
          for (final entry in items.entries)
            CheckedPopupMenuItem(
              value: entry.key,
              checked: selectedId == entry.key,
              child: Text(entry.value),
            ),
        ],
    ],
    child: InputDecorator(
      decoration: InputDecoration(
        enabled: onSelected != null,
        suffixIcon: const Icon(Icons.expand_more),
      ),
      child: Text(selection),
    ),
  );
}
