import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import '../audio/audio_handler.dart';
import '../audio/story_audio.dart';
import '../data/story_repository.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../motion.dart';
import '../widgets/glass.dart';

/// The app-wide handler, set once in main.dart after AudioService.init.
StoryAudioHandler? activeHandler;

void showPlayerSheet(BuildContext context, Story story) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => PlayerSheet(story: story),
  );
}

String _fmt(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  final h = d.inHours;
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

/// Stitch screen 6 — Audio Player (المشغّل الصوتي), light + dark (screens 6 & 11):
/// glass sheet, ornament cover, seek bar, chapter list, ±15s, speeds,
/// sleep timer (minutes / end of chapter / off), favorite, up-next row.
/// Wired to StoryAudioHandler (just_audio + audio_service): background play,
/// lock-screen controls, resume position saved per story.
class PlayerSheet extends StatelessWidget {
  const PlayerSheet({super.key, required this.story});
  final Story story;

  @override
  Widget build(BuildContext context) {
    final handler = activeHandler;
    final scheme = Theme.of(context).colorScheme;
    final state = AppScope.of(context);
    final isFav = state.favStories.contains(story.id);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 60, 10, 10),
      child: GlassSurface(
        borderRadius: const BorderRadius.all(Radius.circular(28)),
        opacity: 0.92,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: handler == null
            ? const SizedBox(
                height: 200,
                child: Center(child: Text('المشغّل غير مهيأ بعد')),
              )
            : SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 18),
                    OrnamentTile(label: story.title.characters.first, size: 120),
                    const SizedBox(height: 14),
                    Text(story.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontFamily: AppFonts.serif, fontSize: 21, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    StreamBuilder<int?>(
                      stream: handler.currentIndexStream,
                      builder: (context, snap) {
                        final idx = (snap.data ?? 0);
                        final ch = story.sections.length > idx ? story.sections[idx].heading : '';
                        return Text(
                          '${story.categoryNameAr}${story.episode != null ? ' • الحلقة ${story.episode}' : ''}${ch.isNotEmpty ? ' • $ch' : ''}',
                          style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    // Seek bar with elapsed / remaining.
                    StreamBuilder<Duration>(
                      stream: handler.positionStream,
                      builder: (context, posSnap) {
                        final pos = posSnap.data ?? Duration.zero;
                        return StreamBuilder<Duration?>(
                          stream: handler.durationStream,
                          builder: (context, durSnap) {
                            final dur = durSnap.data ?? Duration.zero;
                            final max = dur.inMilliseconds.toDouble();
                            return Column(
                              children: [
                                Slider(
                                  value: max == 0 ? 0 : pos.inMilliseconds.clamp(0, max.toInt()).toDouble(),
                                  max: max == 0 ? 1 : max,
                                  onChanged: (v) => handler.seek(Duration(milliseconds: v.toInt())),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(_fmt(pos), style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                                    Text('-${_fmt(dur - pos)}',
                                        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                                  ],
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                    // Controls: prev chapter, -15s, play/pause, +15s, next chapter.
                    StreamBuilder<PlaybackState>(
                      stream: handler.playbackState,
                      builder: (context, snap) {
                        final playing = snap.data?.playing ?? false;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            IconButton(
                              tooltip: 'الفصل السابق',
                              onPressed: handler.skipToPrevious,
                              icon: const Icon(Icons.skip_next, size: 30),
                            ),
                            IconButton(
                              tooltip: 'رجوع 15 ثانية',
                              onPressed: () => handler.seekRelative(-15),
                              icon: const _Seek15Icon(forward: false),
                            ),
                            Pressable(
                              onTap: () => _onPlayPause(handler, state),
                              child: Container(
                                width: 68,
                                height: 68,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.emeraldGlow,
                                ),
                                child: Icon(playing ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 36),
                              ),
                            ),
                            IconButton(
                              tooltip: 'تقديم 15 ثانية',
                              onPressed: () => handler.seekRelative(15),
                              icon: const _Seek15Icon(forward: true),
                            ),
                            IconButton(
                              tooltip: 'الفصل التالي',
                              onPressed: handler.skipToNext,
                              icon: const Icon(Icons.skip_previous, size: 30),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    // Speed selector.
                    StreamBuilder<PlaybackState>(
                      stream: handler.playbackState,
                      builder: (context, snap) {
                        final speed = snap.data?.speed ?? 1.0;
                        return Wrap(
                          spacing: 8,
                          children: [
                            for (final sp in const [0.75, 1.0, 1.25, 1.5, 2.0])
                              Pressable(
                                onTap: () => handler.setSpeed(sp),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: speed == sp ? scheme.primary : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '$sp×',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: speed == sp ? scheme.onPrimary : scheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    // Sleep timer + chapters + favorite row.
                    ValueListenableBuilder<String?>(
                      valueListenable: handler.sleepLabel,
                      builder: (context, label, _) => Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _PlayerAction(
                            icon: Icons.bedtime_outlined,
                            label: label ?? 'مؤقّت النوم',
                            onTap: () => _sleepMenu(context, handler),
                          ),
                          _PlayerAction(
                            icon: Icons.list_outlined,
                            label: 'الفصول',
                            onTap: () => _chaptersSheet(context, handler),
                          ),
                          _PlayerAction(
                            icon: isFav ? Icons.bookmark : Icons.bookmark_border,
                            label: 'المفضلة',
                            onTap: () => state.toggleFavStory(story.id),
                          ),
                          StoryDownloadAction(story: story),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text('التالي في القائمة',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant)),
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'تُبثّ القصص تباعًا فور جاهزية تعليقها الصوتي',
                        style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  /// Play/pause that actually loads the story first when needed.
  /// (Before this fix nothing in the app ever called playStory/playStoryUrls,
  /// so the button toggled an empty player.) A downloaded narration file is
  /// always preferred; streaming the published file is the fallback; a story
  /// whose narration is not published yet has nothing to load — its state is
  /// carried by the download action («الصوت قيد الإنتاج»).
  Future<void> _onPlayPause(StoryAudioHandler handler, AppState state) async {
    if (handler.playing) {
      await handler.pause();
      return;
    }
    if (handler.loadedStoryId == story.id) {
      await handler.play();
      return;
    }
    final resume = state.listenResume(story.id);
    final local = await StoryAudioStore.localFile(story.id);
    if (local != null) {
      await handler.playStory(
        storyId: story.id,
        title: story.title,
        category: story.categoryNameAr,
        files: [local.path],
        chapterTitles: [story.title],
        initialPosition: Duration(seconds: resume.seconds),
      );
    } else if (story.hasAudio) {
      await handler.playStoryUrls(
        storyId: story.id,
        title: story.title,
        category: story.categoryNameAr,
        urls: [storyAudioUrl(story.id)],
        chapterTitles: [story.title],
        initialPosition: Duration(seconds: resume.seconds),
      );
    }
  }

  void _sleepMenu(BuildContext context, StoryAudioHandler handler) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in const [5, 10, 15, 30])
              ListTile(
                title: Text('بعد $m دقيقة'),
                onTap: () {
                  handler.setSleepTimerMinutes(m);
                  Navigator.pop(context);
                },
              ),
            ListTile(
              title: const Text('نهاية الفصل الحالي'),
              onTap: () {
                handler.setSleepTimerEndOfChapter();
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('إيقاف المؤقّت'),
              onTap: () {
                handler.cancelSleepTimer();
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _chaptersSheet(BuildContext context, StoryAudioHandler handler) {
    // Per-section rows only make sense when the loaded queue really has one
    // item per section; a story published as a single narration file has a
    // 1-item queue, so offer "from the beginning" instead of dead rows.
    final perChapter = handler.queueLength > 1 && handler.queueLength == story.sections.length;
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            if (perChapter)
              for (var i = 0; i < story.sections.length; i++)
                ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(story.sections[i].heading),
                  onTap: () async {
                    await handler.seekToChapter(i);
                    if (context.mounted) Navigator.pop(context);
                  },
                )
            else
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.play_arrow, size: 18)),
                title: const Text('الاستماع من البداية'),
                onTap: () async {
                  await handler.seekToChapter(0);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Per-story narration download control (player sheet).
///
/// States, all honest and none of them a dead tap:
/// - narration not published yet → «الصوت قيد الإنتاج», disabled;
/// - published, not downloaded → «تنزيل الصوت», tap downloads from the
///   GitHub Releases manifest URL with live progress (tap again cancels);
/// - downloaded → «تم التنزيل», tap offers deletion;
/// - failure → «إعادة المحاولة».
class StoryDownloadAction extends StatefulWidget {
  const StoryDownloadAction({super.key, required this.story});
  final Story story;

  @override
  State<StoryDownloadAction> createState() => _StoryDownloadActionState();
}

enum _DlState { checking, unpublished, idle, downloading, downloaded, error }

class _StoryDownloadActionState extends State<StoryDownloadAction> {
  _DlState _state = _DlState.checking;
  double? _progress;
  StoryDownloadTask? _task;

  @override
  void initState() {
    super.initState();
    if (!widget.story.hasAudio) {
      _state = _DlState.unpublished;
    } else {
      StoryAudioStore.isDownloaded(widget.story.id).then((done) {
        if (mounted) setState(() => _state = done ? _DlState.downloaded : _DlState.idle);
      });
    }
  }

  @override
  void dispose() {
    _task?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    final task = StoryDownloadTask();
    _task = task;
    setState(() {
      _state = _DlState.downloading;
      _progress = null;
    });
    try {
      await task.run(widget.story.id, (p) {
        if (mounted) setState(() => _progress = p);
      });
      if (mounted) setState(() => _state = _DlState.downloaded);
    } on StoryDownloadCancelled {
      if (mounted) setState(() => _state = _DlState.idle);
    } catch (_) {
      if (mounted) setState(() => _state = _DlState.error);
    } finally {
      _task = null;
    }
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف التنزيل'),
        content: Text('سيتم حذف الملف الصوتي لقصة «${widget.story.title}» من الجهاز.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;
    await StoryAudioStore.delete(widget.story.id);
    if (mounted) setState(() => _state = _DlState.idle);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (IconData icon, String label, VoidCallback? onTap) = switch (_state) {
      _DlState.checking => (Icons.download_outlined, 'التنزيل', null),
      _DlState.unpublished => (Icons.hourglass_top, 'الصوت قيد الإنتاج', null),
      _DlState.idle => (Icons.download_outlined, 'تنزيل الصوت', _start),
      _DlState.downloading => (
          Icons.downloading,
          _progress == null ? 'جارٍ التنزيل…' : 'جارٍ التنزيل ${(_progress! * 100).round()}٪',
          () => _task?.cancel(),
        ),
      _DlState.downloaded => (Icons.download_done, 'تم التنزيل', _confirmDelete),
      _DlState.error => (Icons.refresh, 'إعادة المحاولة', _start),
    };
    return Pressable(
      enabled: onTap != null,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Column(
          children: [
            if (_state == _DlState.downloading)
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  value: _progress,
                  strokeWidth: 2.5,
                ),
              )
            else
              Icon(icon, size: 24, color: scheme.onSurface),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// ±15s seek icon (this Flutter's Icons set has no replay_15/forward_15 glyphs).
class _Seek15Icon extends StatelessWidget {
  const _Seek15Icon({required this.forward});
  final bool forward;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(forward ? Icons.redo : Icons.undo, size: 30),
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Text('15', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}

class _PlayerAction extends StatelessWidget {
  const _PlayerAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      enabled: onTap != null,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Column(
          children: [
            Icon(icon, size: 24, color: scheme.onSurface),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
