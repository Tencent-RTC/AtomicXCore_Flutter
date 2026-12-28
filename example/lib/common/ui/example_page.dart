import 'package:flutter/material.dart';

import '../localization/app_localized.dart';
import 'page_title.dart';

class ExamplePage extends StatelessWidget {
  const ExamplePage({
    super.key,
    required this.title,
    required this.body,
    this.onBack,
    this.confirmBack = false,
    this.actions,
    this.video = false,
  });

  final String title;
  final Widget body;
  final VoidCallback? onBack;
  final bool confirmBack, video;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !confirmBack,
    onPopInvokedWithResult: (popped, _) {
      if (!popped && confirmBack) onBack?.call();
    },
    child: Scaffold(
      resizeToAvoidBottomInset: !video,
      extendBodyBehindAppBar: video,
      appBar: AppBar(
        toolbarHeight: PageTitle.heightOf(context),
        leading: IconButton(
          tooltip: context.l.commonBack,
          icon: const BackButtonIcon(),
          onPressed: onBack ?? () => Navigator.maybePop(context),
        ),
        backgroundColor: video ? Colors.black54 : null,
        foregroundColor: video ? Colors.white : null,
        iconTheme: video ? const IconThemeData(color: Colors.white) : null,
        title: PageTitle(title, color: video ? Colors.white : null),
        actions: actions,
      ),
      body: body,
    ),
  );
}
