import 'package:flutter/material.dart';

import '../localization/app_localized.dart';

class ApplicationRow extends StatelessWidget {
  const ApplicationRow({
    super.key,
    required this.name,
    required this.onAccept,
    required this.onDecline,
  });
  final String name;
  final VoidCallback? onAccept, onDecline;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(name),
      Wrap(
        children: [
          TextButton(
            onPressed: onDecline,
            child: Text(context.l.coGuestHostDecline),
          ),
          FilledButton.tonal(
            onPressed: onAccept,
            child: Text(context.l.coGuestHostAccept),
          ),
        ],
      ),
    ],
  );
}
