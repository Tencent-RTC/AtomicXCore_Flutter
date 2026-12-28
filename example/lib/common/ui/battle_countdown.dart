import 'dart:async';
import 'package:flutter/material.dart';
import '../localization/app_localized.dart';

class BattleCountdown extends StatefulWidget {
  const BattleCountdown(this.endSeconds, {super.key, required this.onEnd});
  final int endSeconds;
  final VoidCallback? onEnd;
  @override
  State<BattleCountdown> createState() => _BattleCountdownState();
}

class _BattleCountdownState extends State<BattleCountdown> {
  late final Timer timer;
  int get remaining =>
      (widget.endSeconds - DateTime.now().millisecondsSinceEpoch ~/ 1000).clamp(
        0,
        3600,
      );

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (remaining == 0) timer.cancel();
      setState(() {});
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = remaining;
    String digits(int n) => n.toString().padLeft(2, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          context.l.battleCountdown(
            '${digits(left ~/ 60)}:${digits(left % 60)}',
          ),
          textAlign: TextAlign.center,
        ),
        FilledButton(onPressed: widget.onEnd, child: Text(context.l.battleEnd)),
      ],
    );
  }
}
