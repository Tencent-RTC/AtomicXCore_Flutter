import 'package:flutter/material.dart';

class SubmitButton extends StatelessWidget {
  const SubmitButton(
    this.label, {
    super.key,
    required this.busy,
    required this.onSubmit,
  });
  final String label;
  final bool busy;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy ? null : onSubmit,
    child: Wrap(
      spacing: 8,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (busy)
          const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator.adaptive(strokeWidth: 2),
          ),
        Text(label, textAlign: TextAlign.center),
      ],
    ),
  );
}
