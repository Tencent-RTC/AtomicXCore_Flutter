import 'package:flutter/material.dart';

class OptionRow extends StatelessWidget {
  const OptionRow({super.key, required this.children, this.spacing = 12});
  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (compactWidth(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: children,
      );
    }
    return Row(
      spacing: spacing,
      children: [for (final item in children) Expanded(child: item)],
    );
  }
}

bool compactWidth(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 350 ||
    MediaQuery.textScalerOf(context).scale(16) > 20;
