import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// MusicStore takes a file path. Each request gets its own URL because music
/// events identify the track by URL, even when the same song is replayed.
class MusicFile {
  const MusicFile(this.path, {this.release});
  final String path;
  final VoidCallback? release;

  static Future<MusicFile> fromAsset(String name, int id) async {
    final data = await rootBundle.load('assets/audio/$name.wav');
    final cache = await getTemporaryDirectory();
    final file = File(
      '${cache.path}/${name}_${DateTime.now().microsecondsSinceEpoch}_$id.wav',
    );
    Future<void> remove() async {
      try {
        await file.delete();
      } on FileSystemException {
        // The OS may already have evicted this cache entry.
      }
    }

    try {
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
      return MusicFile(file.path, release: remove);
    } catch (_) {
      await remove();
      rethrow;
    }
  }
}
