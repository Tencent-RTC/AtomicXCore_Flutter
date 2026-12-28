import 'package:flutter/material.dart';

import '../live_id.dart';
import '../localization/app_localized.dart';
import 'form_input.dart';
import 'notice.dart';

/// One ID field for playback and interaction. The caller chooses the action.
class RoomEntry extends StatefulWidget {
  const RoomEntry({
    super.key,
    required this.input,
    required this.action,
    required this.onSubmit,
    this.error,
    this.label,
    this.onEdit,
    this.joining = false,
    this.hostButton,
  });
  final TextEditingController input;
  final String action;
  final String? label;
  final ValueChanged<String> onSubmit;
  final bool joining;
  final String? error;
  final VoidCallback? onEdit;
  final Widget? hostButton;
  @override
  State<RoomEntry> createState() => _RoomEntryState();
}

class _RoomEntryState extends State<RoomEntry> {
  String? invalid;
  void _submitLiveId() {
    if (widget.joining || !widget.input.value.composing.isCollapsed) return;
    final id = widget.input.text.trim();
    setState(() => invalid = validateLiveId(id, context.l));
    if (invalid != null) return;
    FocusScope.of(context).unfocus();
    widget.input.text = id;
    widget.onSubmit(id);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (widget.hostButton case final host?) ...[
          host,
          Text(l.channelOr, textAlign: TextAlign.center),
        ],
        FormInput(
          inputKey: const Key('room.liveID'),
          label: widget.label ?? l.commonLiveID,
          hint: l.commonEnterLiveID,
          controller: widget.input,
          identifier: true,
          enabled: !widget.joining,
          action: TextInputAction.go,
          onChanged: (_) {
            if (widget.error != null) widget.onEdit?.call();
            if (invalid != null) setState(() => invalid = null);
          },
          onSubmitted: _submitLiveId,
        ),
        FilledButton(
          key: const Key('room.submit'),
          onPressed: widget.joining ? null : _submitLiveId,
          child: Text(widget.action, textAlign: TextAlign.center),
        ),
        if (invalid ?? widget.error case final problem?)
          Notice(problem, error: true),
      ],
    );
  }
}
