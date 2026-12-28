import 'package:flutter/material.dart';

class Notice extends StatelessWidget {
  const Notice(this.text, {super.key, this.error = false, this.center = false});
  final String text;
  final bool error, center;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      text,
      textAlign: center ? TextAlign.center : null,
      style: TextStyle(
        fontSize: 13,
        color: error
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}
