import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Story narration distribution scheme.
///
/// Narration MP3s (our own pre-generated voice — never system TTS) are
/// published as assets of ONE GitHub Release of this app's repo. The single
/// base constant below is the only place the location is defined:
///
///   `kStoryAudioBaseUrl` + `/<storyId>.mp3`
///
/// A story's narration counts as published when its catalogue entry says so
/// (`Story.hasAudio`); until then the UI shows the honest «الصوت قيد الإنتاج»
/// state and no URL is ever requested.
const String kStoryAudioBaseUrl =
    'https://github.com/ahmedking2005/SiyarWaNoor/releases/download/audio-v1';

/// Per-story narration file name, derived from the story id alone.
String storyAudioFileName(String storyId) => '$storyId.mp3';

/// Full download URL for a story's narration file.
String storyAudioUrl(String storyId) => '$kStoryAudioBaseUrl/${storyAudioFileName(storyId)}';

/// Thrown when a download is cancelled by the user (partial file removed).
class StoryDownloadCancelled implements Exception {
  const StoryDownloadCancelled();
  @override
  String toString() => 'StoryDownloadCancelled';
}

/// On-disk store for downloaded narration files:
/// `applicationDocuments/audio/<storyId>.mp3`.
/// The filesystem is the single source of truth for "downloaded" — no
/// separate flag can drift out of sync with the actual files.
class StoryAudioStore {
  StoryAudioStore._();

  static Future<Directory> audioDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'audio'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<File> fileFor(String storyId) async {
    final dir = await audioDir();
    return File(p.join(dir.path, storyAudioFileName(storyId)));
  }

  /// The local narration file if it has been downloaded, otherwise null.
  /// Playback always prefers this file over streaming.
  static Future<File?> localFile(String storyId) async {
    final f = await fileFor(storyId);
    return await f.exists() ? f : null;
  }

  static Future<bool> isDownloaded(String storyId) async => (await localFile(storyId)) != null;

  static Future<int> localSize(String storyId) async {
    final f = await localFile(storyId);
    return f == null ? 0 : f.length();
  }

  static Future<void> delete(String storyId) async {
    final f = await fileFor(storyId);
    if (await f.exists()) await f.delete();
  }

  /// Ids of all stories whose narration file is currently on disk.
  static Future<Set<String>> downloadedIds() async {
    final dir = await audioDir();
    final ids = <String>{};
    await for (final e in dir.list()) {
      if (e is File && e.path.endsWith('.mp3')) {
        ids.add(p.basenameWithoutExtension(e.path));
      }
    }
    return ids;
  }

  /// Total bytes currently used by downloaded narration.
  static Future<int> totalDownloadedBytes() async {
    final dir = await audioDir();
    var total = 0;
    await for (final e in dir.list()) {
      if (e is File && e.path.endsWith('.mp3')) total += await e.length();
    }
    return total;
  }
}

/// One in-flight narration download. Streams to `<storyId>.mp3.part` and
/// renames on success, so a failed/cancelled attempt never leaves a file
/// that looks complete. Progress is reported as a 0..1 fraction, or null
/// when the server gives no content length (indeterminate).
class StoryDownloadTask {
  final HttpClient _client = HttpClient();
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    _client.close(force: true);
  }

  Future<File> run(String storyId, void Function(double? progress) onProgress) async {
    final target = await StoryAudioStore.fileFor(storyId);
    final part = File('${target.path}.part');
    try {
      final request = await _client.getUrl(Uri.parse(storyAudioUrl(storyId)));
      request.followRedirects = true;
      request.maxRedirects = 5;
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(storyAudioUrl(storyId)));
      }
      final total = response.contentLength;
      var received = 0;
      final sink = part.openWrite();
      try {
        await for (final chunk in response) {
          if (_cancelled) throw const StoryDownloadCancelled();
          sink.add(chunk);
          received += chunk.length;
          onProgress(total > 0 ? (received / total).clamp(0, 1) : null);
        }
      } finally {
        await sink.close();
      }
      if (_cancelled) throw const StoryDownloadCancelled();
      if (await target.exists()) await target.delete();
      await part.rename(target.path);
      return target;
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    } finally {
      _client.close();
    }
  }
}
