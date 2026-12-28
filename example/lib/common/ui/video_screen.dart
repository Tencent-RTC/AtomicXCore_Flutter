import 'package:flutter/material.dart';

import 'example_page.dart';
import 'video_panel.dart';

/// Keep the mounted canvas in place when controls or keyboard insets change.
class VideoScreen extends StatelessWidget {
  const VideoScreen({
    super.key,
    required this.title,
    required this.video,
    required this.onBack,
    required this.solid,
    required this.panel,
    this.confirmBack = false,
    this.placeholder,
  });

  final Widget? video;
  final String title;
  final Widget? panel;
  final VoidCallback onBack;
  final bool solid, confirmBack;
  final String? placeholder;

  @override
  Widget build(BuildContext context) => ExamplePage(
    title: title,
    video: true,
    onBack: onBack,
    confirmBack: confirmBack,
    body: ColoredBox(
      color: const Color(0xff182333),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ?video,
          if (placeholder != null)
            ColoredBox(
              color: const Color(0xff182333),
              child: Align(
                alignment: const Alignment(0, -.46),
                child: Text(
                  placeholder!,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          if (panel case final controls?)
            SafeArea(
              minimum: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: VideoPanel(solid: solid, child: controls),
            ),
        ],
      ),
    ),
  );
}
