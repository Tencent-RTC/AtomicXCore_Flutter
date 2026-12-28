import 'package:flutter/material.dart';

import 'panel_row.dart';

/// Newest first in the data, newest at the bottom on screen.
class CommentHistory extends StatelessWidget {
  const CommentHistory(this.comments, {super.key});
  final List<(String, String)> comments;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .4,
    child: ListView.builder(
      reverse: true,
      padding: EdgeInsets.zero,
      itemCount: comments.length,
      itemBuilder: (_, index) =>
          PanelRow(comments[index].$1, comments[index].$2),
    ),
  );
}
