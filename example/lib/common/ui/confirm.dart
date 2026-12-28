import 'package:flutter/material.dart';

import '../localization/app_localized.dart';

Future<bool> confirmAction(
  BuildContext context,
  String title,
  String message,
  String accept, {
  String? cancel,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(cancel ?? ctx.l.commonCancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                accept,
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
            ),
          ],
        ),
      ) ??
      false;
}

Future<bool> confirmHostExit(BuildContext context, {required bool starting}) {
  final l = context.l;
  return confirmAction(
    context,
    starting ? l.startLiveCancelStartTitle : l.startLiveEndTitle,
    starting ? l.startLiveCancelStartMessage : l.startLiveEndMessage,
    starting ? l.startLiveCancelStart : l.startLiveEnd,
  );
}
