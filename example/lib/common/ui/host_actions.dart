import 'package:flutter/material.dart';

/// Stack paired actions when the labels need more room.
class HostActions extends StatelessWidget {
  const HostActions(
    this.label,
    this.onTap, {
    super.key,
    this.status,
    this.alternative,
    this.onAlternative,
  });
  final String label;
  final String? status, alternative;
  final VoidCallback? onTap, onAlternative;

  @override
  Widget build(BuildContext context) {
    final buttons = [
      FilledButton(
        onPressed: onTap,
        child: Text(label, textAlign: TextAlign.center),
      ),
      if (alternative != null)
        FilledButton.tonal(
          onPressed: onAlternative,
          child: Text(alternative!, textAlign: TextAlign.center),
        ),
    ];
    final stack =
        MediaQuery.textScalerOf(context).scale(16) > 20 ||
        MediaQuery.sizeOf(context).width < 360;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (status != null) Text(status!, textAlign: TextAlign.center),
        if (stack || buttons.length == 1)
          ...buttons
        else
          Row(
            spacing: 8,
            children: [for (final button in buttons) Expanded(child: button)],
          ),
      ],
    );
  }
}
