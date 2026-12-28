// Keep the configuration filename consistent with the native examples.
// ignore_for_file: file_names

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

// For local testing only. In production, request a UserSig from your server.
abstract final class GenerateTestUserSig {
  static const int sdkAppID = 0;
  static const String secretKey = '';

  static bool get isConfigured =>
      sdkAppID > 0 && sdkAppID <= 0x7fffffff && secretKey.isNotEmpty;

  static String genTestUserSig(String identifier) {
    if (!isConfigured || identifier.isEmpty) return '';
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    const expiry = 86400;
    final content =
        'TLS.identifier:$identifier\n'
        'TLS.sdkappid:$sdkAppID\n'
        'TLS.time:$now\n'
        'TLS.expire:$expiry\n';
    final signature = Hmac(
      sha256,
      utf8.encode(secretKey),
    ).convert(utf8.encode(content));
    final payload = jsonEncode({
      'TLS.ver': '2.0',
      'TLS.identifier': identifier,
      'TLS.sdkappid': sdkAppID,
      'TLS.time': now,
      'TLS.expire': expiry,
      'TLS.sig': base64Encode(signature.bytes),
    });
    return base64Encode(
      zlib.encode(utf8.encode(payload)),
    ).replaceAll('+', '*').replaceAll('/', '-').replaceAll('=', '_');
  }
}
