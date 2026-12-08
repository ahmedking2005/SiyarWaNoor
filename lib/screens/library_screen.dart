import 'package:flutter/material.dart';
import '../data/hadith_repository.dart';
import '../data/story_repository.dart';
import '../state/app_state.dart';
import '../motion.dart';
import '../widgets/glass.dart';
import '../widgets/hadith_card.dart';
import 'hadith_reader_screen.dart';
import 'settings_screen.dart';
import 'story_reader_screen.dart';

/// Stitch screen 8 — My Library (مكتبتي): segmented [المفضلة | التنزيلات | الأخيرة],
/// downloads grouped by category with a storage bar.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.repo, required this.stories});
  final HadithRepository repo;
  final StoryRepository stories;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return GlowBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 0),
              child: Row(
                children: [
                  Expanded(child: Text('مكتبتي', style: Theme.of(context).textTheme.displayLarge)),
                  IconButton(
                    tooltip: 'الإعدادات',
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () => pushSpring(context, const SettingsScreen()),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: GlassSegmented(
                labels: const ['المفضلة', 'التنزيلات', 'الأخيرة'],
                index: _tab,
                onSelect: (i) => setState(() => _tab = i),
              ),
            ),
            Expanded(
              child: switch (_tab) {
                0 => _Favorites(repo: widget.repo, stories: widget.stories),
                1 => _Downloads(stories: widget.stories),
                _ => _Recent(repo: widget.repo, stories: widget.stories),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Favorites extends StatelessWidget {
  const _Favorites({required this.repo, required this.stories});
  final HadithRepository repo;
  final StoryRepository stories;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return FutureBuilder<List<Story>>(
      future: stories.load(),
      builder: (context, snap) {
        final favStoryItems = (snap.data ?? []).where((s) => state.favStories.contains(s.id)).toList();
        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 120, top: 8),
          children: [
            if (favStoryItems.isEmpty && state.favHadith.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('لا عناصر محفوظة بعد — احفظ حديثًا أو قصة من علامة المفضلة')),
              ),
            for (final s in favStoryItems)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Dismissible(
                  key: ValueKey('fav-${s.id}'),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => state.toggleFavStory(s.id),
                  background: Container(
                    decoration: BoxDecoration(color: Colors.red.shade400, borderRadius: BorderRadius.circular(18)),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 20),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  child: SurfaceCard(
                    onTap: s.isReady ? () => pushSpring(context, StoryReaderScreen(story: s)) : null,
                    child: Row(
                      children: [
                        OrnamentTile(label: s.title.characters.first, size: 44),
                        const SizedBox(width: 12),
                        Expanded(child: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w600))),
                      ],
                    ),
                  ),
                ),
              ),
            for (final key in state.favHadith)
              FutureBuilder<Hadith?>(
                future: repo.byKey(key.split(':').first, key.split(':').last),
                builder: (context, hSnap) {
                  final h = hSnap.data;
                  if (h == null) return const SizedBox.shrink();
                  return Dismissible(
                    key: ValueKey('fav-$key'),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) => state.toggleFavHadith(key),
                    background: Container(color: Colors.red.shade400),
                    child: HadithCard(hadith: h, bookName: h.collectionNameAr),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _Downloads extends StatelessWidget {
  const _Downloads({required this.stories});
  final StoryRepository stories;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
      children: [
        // Storage usage bar (Stitch) — real state: nothing downloaded yet.
        Text('مساحة التنزيلات', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: const LinearProgressIndicator(value: 0, minHeight: 8),
        ),
        const SizedBox(height: 6),
        Text('0 ميجا مستخدمة', style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant)),
        const SizedBox(height: 22),
        const Center(
          child: Column(
            children: [
              OrnamentTile(label: '✦', size: 64),
              SizedBox(height: 12),
              Text('لا تنزيلات بعد'),
              SizedBox(height: 4),
              Text(
                'حزم الصوت تُنشر تباعًا بعد اعتماد صوت الراوي،\nوستظهر هنا مجمّعة حسب التصنيف مع أحجامها.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, height: 1.6),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Recent extends StatelessWidget {
  const _Recent({required this.repo, required this.stories});
  final HadithRepository repo;
  final StoryRepository stories;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return FutureBuilder<List<Story>>(
      future: stories.load(),
      builder: (context, snap) {
        final all = snap.data ?? [];
        final recentStories = state.recentStories
            .map((id) => all.where((s) => s.id == id).firstOrNull)
            .whereType<Story>()
            .toList();
        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 120, top: 8),
          children: [
            if (recentStories.isEmpty && state.recentHadith.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('لا عناصر حديثة بعد — ابدأ القراءة وستظهر هنا')),
              ),
            for (final s in recentStories)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: SurfaceCard(
                  onTap: s.isReady ? () => pushSpring(context, StoryReaderScreen(story: s)) : null,
                  child: Row(
                    children: [
                      OrnamentTile(label: s.title.characters.first, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text('أكمل القراءة', style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      const Icon(Icons.play_circle_fill, color: Color(0xFF0D5C46), size: 26),
                    ],
                  ),
                ),
              ),
            for (final key in state.recentHadith)
              FutureBuilder<HadithBook?>(
                future: repo.book(key.split(':').first, int.tryParse(key.split(':').last) ?? 0),
                builder: (context, bSnap) {
                  final b = bSnap.data;
                  if (b == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: SurfaceCard(
                      onTap: () => pushSpring(context, HadithReaderScreen(repo: repo, book: b)),
                      child: Row(
                        children: [
                          const OrnamentTile(label: 'ح', size: 44),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(b.nameAr, style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text(b.collection == 'bukhari' ? 'صحيح البخاري' : 'صحيح مسلم',
                                    style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
