import 'package:flutter/material.dart';

/// Wrap at the toolbar's actual width before scaling an unusually long title.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  static double heightOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(18) > 21 ? 72 : 56;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => SizedBox(
      height: heightOf(context) - 4,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: bounds.maxWidth),
          child: Text(
            text,
            softWrap: true,
            overflow: TextOverflow.visible,
            textAlign: TextAlign.center,
            style: TextStyle(color: color),
          ),
        ),
      ),
    ),
  );
}
