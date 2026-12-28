import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../localization/app_localized.dart';
import 'panel_row.dart';

/// Both host lists revalidate the selected member after the menu closes.
class MemberMenu extends StatelessWidget {
  const MemberMenu({
    super.key,
    required this.title,
    required this.detail,
    required this.toggleLabel,
    required this.removeLabel,
    required this.onToggle,
    required this.onRemove,
    required this.enabled,
  });
  final String title, detail, toggleLabel, removeLabel;
  final VoidCallback onToggle, onRemove;
  final bool enabled;
  Future<void> _showMemberActions(BuildContext context) async {
    // Keep the actions attached to this snapshot. The panel rechecks the
    // selected member and the current SDK state after the sheet closes.
    final action = await showCupertinoModalPopup<VoidCallback>(
      context: context,
      builder: (sheet) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(sheet, onToggle),
            child: Text(toggleLabel),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(sheet, onRemove),
            child: Text(removeLabel),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(sheet),
          child: Text(sheet.l.commonCancel),
        ),
      ),
    );
    if (context.mounted) action?.call();
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: enabled ? () => _showMemberActions(context) : null,
    child: PanelRow(title, detail),
  );
}
