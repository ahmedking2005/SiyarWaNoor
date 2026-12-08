import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'audio/audio_handler.dart';
import 'data/hadith_repository.dart';
import 'data/story_repository.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/player_screen.dart';
import 'screens/sahihs_screen.dart';
import 'screens/search_screen.dart';
import 'screens/stories_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'widgets/glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();

  // Background audio (pre-generated narration files only — no system TTS).
  final handler = await AudioService.init(
    builder: () => StoryAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.ahmed.siyarwanoor.audio',
      androidNotificationChannelName: 'تشغيل القصص الصوتية',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );
  await handler.initSession();
  handler.onProgress = state.saveListenProgress;
  activeHandler = handler;

  runApp(SiyarApp(state: state, handler: handler));
}

class SiyarApp extends StatelessWidget {
  const SiyarApp({super.key, required this.state, required this.handler});
  final AppState state;
  final StoryAudioHandler handler;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: 'سِيَر ونور',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: state.themeMode,
          home: RootShell(handler: handler),
        ),
      ),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key, required this.handler});
  final StoryAudioHandler handler;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  final _hadithRepo = HadithRepository();
  final _storyRepo = StoryRepository();
  final _sahihsKey = GlobalKey<SahihsScreenState>();
  final _storiesKey = GlobalKey<StoriesScreenState>();
  int _tab = 0;

  void _go(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Tab content: spring crossfade/slide between tabs (never a jump cut).
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 380),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            // Render ONLY the incoming screen. The default layout stacks the
            // outgoing and incoming screens in a Stack for the whole 380ms
            // crossfade, so mid-switch (often mid-fling) the previous tab's
            // header/chips painted straight over the new tab's content —
            // the "elements overlap" ghosting in Ahmed's recording (Stories
            // title + chips visible on top of My Library). Dropping the
            // outgoing child keeps the fade/slide-in with zero overlap.
            layoutBuilder: (currentChild, previousChildren) =>
                currentChild ?? const SizedBox.shrink(),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0, 0.015), end: Offset.zero).animate(anim),
                child: child,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey(_tab),
              child: switch (_tab) {
                0 => HomeScreen(
                    repo: _hadithRepo,
                    stories: _storyRepo,
                    onOpenSahihs: (c) {
                      _go(1);
                      WidgetsBinding.instance.addPostFrameCallback(
                          (_) => _sahihsKey.currentState?.openCollection(c));
                    },
                    onOpenStories: (cat) {
                      _go(2);
                      WidgetsBinding.instance.addPostFrameCallback(
                          (_) => _storiesKey.currentState?.openCategory(cat));
                    },
                    onOpenSearch: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => SearchScreen(repo: _hadithRepo, stories: _storyRepo)),
                    ),
                  ),
                1 => SahihsScreen(key: _sahihsKey, repo: _hadithRepo, stories: _storyRepo),
                2 => StoriesScreen(key: _storiesKey, stories: _storyRepo),
                _ => LibraryScreen(repo: _hadithRepo, stories: _storyRepo),
              },
            ),
          ),
          // Floating chrome: mini-player (when playing) + capsule bottom bar.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MiniPlayer(handler: widget.handler, stories: _storyRepo),
                GlassBottomBar(
                  index: _tab,
                  items: const [
                    (icon: Icons.home_rounded, label: 'الرئيسية'),
                    (icon: Icons.menu_book_rounded, label: 'الصحيحان'),
                    (icon: Icons.auto_stories_rounded, label: 'القصص'),
                    (icon: Icons.bookmark_rounded, label: 'مكتبتي'),
                  ],
                  onSelect: _go,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact mini-player floating above the bottom bar (Stitch screen 6, second state).
/// Renders only while a story is actually loaded in the player.
class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.handler, required this.stories});
  final StoryAudioHandler handler;
  final StoryRepository stories;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MediaItem?>(
      stream: handler.mediaItem,
      builder: (context, snap) {
        final item = snap.data;
        if (item == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
          child: GlassSurface(
            borderRadius: BorderRadius.circular(999),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                StreamBuilder<PlaybackState>(
                  stream: handler.playbackState,
                  builder: (context, ps) {
                    final playing = ps.data?.playing ?? false;
                    return GestureDetector(
                      onTap: playing ? handler.pause : handler.play,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF0D5C46)),
                        child: Icon(playing ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 22),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      final storyId = item.extras?['storyId'] as String?;
                      final all = await stories.load();
                      final story = all.where((s) => s.id == storyId).firstOrNull;
                      if (story != null && context.mounted) showPlayerSheet(context, story);
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        StreamBuilder<Duration>(
                          stream: handler.positionStream,
                          builder: (context, pos) {
                            final total = item.duration?.inMilliseconds ?? 0;
                            final cur = (pos.data ?? Duration.zero).inMilliseconds;
                            return LinearProgressIndicator(
                              value: total == 0 ? 0 : (cur / total).clamp(0, 1).toDouble(),
                              minHeight: 3,
                              borderRadius: BorderRadius.circular(3),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'إيقاف',
                  icon: const Icon(Icons.close, size: 19),
                  onPressed: handler.stop,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
