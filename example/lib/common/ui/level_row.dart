import 'package:flutter/material.dart';

import '../example_theme.dart';
import 'option_row.dart';

class LevelRow extends StatelessWidget {
  const LevelRow(
    this.label,
    this.value,
    this.onChanged, {
    super.key,
    this.max = 100,
    this.onChangeEnd,
    this.indicator,
    this.divisions = 100,
  });
  final String label;
  final num value;
  final double max;
  final int? divisions;
  final String? indicator;
  final ValueChanged<double>? onChanged, onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final slider = Semantics(
      label: label,
      child: SizedBox(
        height: 44,
        child: Slider.adaptive(
          value: value.clamp(0, max).toDouble(),
          activeColor: onChanged == null ? Colors.black26 : accent,
          max: max,
          divisions: divisions,
          semanticFormatterCallback: (v) => indicator ?? v.round().toString(),
          onChangeEnd: onChangeEnd,
          onChanged: onChanged,
        ),
      ),
    );
    final amount = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 32),
      child: Text(
        indicator ?? value.round().toString(),
        textAlign: TextAlign.end,
        style: formLabelStyle,
      ),
    );
    final title = Text(label, style: const TextStyle(fontSize: 15));
    if (compactWidth(context) || (indicator?.length ?? 0) > 6) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [title, amount],
          ),
          slider,
        ],
      );
    }
    return Row(
      spacing: 6,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 124),
          child: title,
        ),
        Expanded(child: slider),
        amount,
      ],
    );
  }
}
