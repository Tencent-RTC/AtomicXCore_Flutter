import 'dart:convert';
import 'dart:math';

import 'localization/app_localized.dart';

String? validateLiveId(String id, AppLocalizations l) {
  if (id.isEmpty || utf8.encode(id).length > 48) return l.commonInvalidLiveID;
  if (id.contains('?')) return l.commonInvalidLiveIDQuestionMark;
  return null;
}

String hostLiveId(String userId) {
  final id = 'live_$userId';
  if (!id.contains('?') && utf8.encode(id).length <= 48) return id;
  final suffix = Random.secure().nextInt(1 << 32).toRadixString(16);
  return 'live_${DateTime.now().microsecondsSinceEpoch}_$suffix';
}
