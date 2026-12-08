import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Background audio handler for PRE-GENERATED narration files only.
/// There is deliberately NO text-to-speech anywhere in this app
/// (Ahmed's requirement: our own human-like voice, never the system robot voice).
///
/// A story's audio is a list of chapter files (one per story section).
/// Each chapter is a queue item: id = `"<storyId>#<chapterIndex>"`.
class StoryAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  StoryAudioHandler() {
    _player.playbackEventStream.map(_transformEvent).listen(playbackState.add);
    _player.currentIndexStream.listen((i) {
      if (_sleepAtChapterEnd && i != null && _lastIndex != null && i != _lastIndex) {
        _sleepAtChapterEnd = false;
        sleepLabel.value = null;
        pause();
      }
      _lastIndex = i;
    });
    _player.positionStream.listen((pos) {
      final item = mediaItem.value;
      if (item == null) return;
      final storyId = item.extras?['storyId'] as String?;
      if (storyId == null) return;
      final secs = pos.inSeconds;
      if ((secs - _lastSavedSecond).abs() >= 5) {
        _lastSavedSecond = secs;
        onProgress?.call(storyId, _player.currentIndex ?? 0, secs);
      }
    });
  }

  final AudioPlayer _player = AudioPlayer();
  int? _lastIndex;
  int _lastSavedSecond = -100;
  Timer? _sleepTimer;
  bool _sleepAtChapterEnd = false;

  /// UI-visible sleep timer state: null = off, otherwise a human label.
  final ValueNotifier<String?> sleepLabel = ValueNotifier(null);

  /// Wired by main.dart to AppState.saveListenProgress.
  void Function(String storyId, int chapter, int seconds)? onProgress;

  AudioPlayer get rawPlayer => _player;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<int?> get currentIndexStream => _player.currentIndexStream;
  bool get playing => _player.playing;
  double get speed => _player.speed;

  Future<void> initSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());
  }

  /// Play a story from its local chapter files (downloaded or bundled).
  /// [files] are absolute file paths, one per chapter/section.
  Future<void> playStory({
    required String storyId,
    required String title,
    required String category,
    required List<String> files,
    required List<String> chapterTitles,
    int initialChapter = 0,
    Duration initialPosition = Duration.zero,
  }) async {
    final items = <MediaItem>[];
    final sources = <AudioSource>[];
    for (var i = 0; i < files.length; i++) {
      final item = MediaItem(
        id: '$storyId#$i',
        title: title,
        album: category,
        artist: chapterTitles.length > i ? chapterTitles[i] : title,
        extras: {'storyId': storyId, 'chapter': i},
      );
      items.add(item);
      sources.add(AudioSource.file(files[i], tag: item));
    }
    queue.add(items);
    await _player.setAudioSources(
      sources,
      initialIndex: initialChapter.clamp(0, files.length - 1),
      initialPosition: initialPosition,
    );
    play();
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() async {
    await _player.pause();
    final item = mediaItem.value;
    final storyId = item?.extras?['storyId'] as String?;
    if (storyId != null) {
      onProgress?.call(storyId, _player.currentIndex ?? 0, _player.position.inSeconds);
    }
  }

  @override
  Future<void> stop() async {
    cancelSleepTimer();
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> seekToChapter(int index) => _player.seek(Duration.zero, index: index);

  @override
  Future<void> skipToNext() => _player.seekToNext();

  @override
  Future<void> skipToPrevious() => _player.seekToPrevious();

  @override
  Future<void> setSpeed(double speed) async {
    await super.setSpeed(speed);
    await _player.setSpeed(speed);
  }

  Future<void> seekRelative(int seconds) async {
    final target = _player.position + Duration(seconds: seconds);
    await _player.seek(target < Duration.zero ? Duration.zero : target);
  }

  /// Sleep timer per Stitch player screen: fixed minutes or end-of-chapter.
  void setSleepTimerMinutes(int? minutes) {
    _sleepTimer?.cancel();
    _sleepAtChapterEnd = false;
    if (minutes == null) {
      sleepLabel.value = null;
      return;
    }
    sleepLabel.value = 'مؤقّت النوم: $minutes دقيقة';
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      sleepLabel.value = null;
      pause();
    });
  }

  void setSleepTimerEndOfChapter() {
    _sleepTimer?.cancel();
    _sleepAtChapterEnd = true;
    sleepLabel.value = 'مؤقّت النوم: نهاية الفصل';
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepAtChapterEnd = false;
    sleepLabel.value = null;
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.stop,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.setSpeed,
      },
      androidCompactActionIndices: const [0, 1, 3],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: event.currentIndex,
    );
  }
}
