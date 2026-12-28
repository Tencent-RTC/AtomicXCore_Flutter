import 'package:flutter/material.dart';

import '../example_theme.dart';

class PanelRow extends StatelessWidget {
  const PanelRow(this.title, this.detail, {super.key});
  final String title, detail;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 48),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0x303c3c43), width: 0)),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: const TextStyle(fontSize: 15)),
        Text(
          detail,
          style: const TextStyle(fontSize: 12, color: secondaryLabel),
        ),
      ],
    ),
  );
}
