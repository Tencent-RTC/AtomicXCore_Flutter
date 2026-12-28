import 'package:flutter/material.dart';

class MetricsTable extends StatelessWidget {
  const MetricsTable(this.title, this.rows, {super.key});
  final String title;
  final Map<String, Object?> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      Semantics(
        header: true,
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
      for (final row in rows.entries)
        MergeSemantics(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text(row.key),
              Text(
                row.value?.toString() ?? '—',
                style: const TextStyle(
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
