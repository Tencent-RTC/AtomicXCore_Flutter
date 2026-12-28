import 'package:flutter/material.dart';

/// Only the panel surface is translucent. Controls and video keep their opacity.
class VideoPanel extends StatelessWidget {
  const VideoPanel({super.key, required this.child, required this.solid});
  final Widget child;
  final bool solid;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, bounds) => Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: bounds.maxHeight * .68,
            maxWidth: 650,
          ),
          child: Material(
            color: Colors.white.withValues(
              alpha: solid || MediaQuery.highContrastOf(context) ? 1 : .75,
            ),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(14),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        ),
      ),
    ),
  );
}
