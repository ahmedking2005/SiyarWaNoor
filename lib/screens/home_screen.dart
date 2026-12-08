import 'package:flutter/material.dart';
import '../data/hadith_repository.dart';
import '../data/story_repository.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../motion.dart';
import '../widgets/glass.dart';
import '../widgets/hadith_card.dart';
import 'story_reader_screen.dart';

/// Stitch screen 1 — Home (الرئيسية), light + dark variants (screens 1 & 10).
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.repo,
    required this.stories,
    required this.onOpenSahihs,
    required this.onOpenStories,
    required this.onOpenSearch,
  });
  final HadithRepository repo;
  final StoryRepository stories;
  final void Function(String collection) onOpenSahihs;
  final void Function(String? category) onOpenStories;
  final VoidCallback onOpenSearch;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlowBackground(
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('السلام عليكم', style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 2),
                  Text('سِيَر ونور', style: Theme.of(context).textTheme.displayLarge),
                  const SizedBox(height: 14),
                  // Glass search pill (Stitch).
                  Pressable(
                    onTap: onOpenSearch,
                    child: GlassSurface(
                      borderRadius: BorderRadius.circular(999),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                      child: Row(
                        children: [
                          Icon(Icons.search, color: scheme.onSurfaceVariant, size: 20),
                          const SizedBox(width: 8),
                          Text('ابحث في الأحاديث والقصص…',
                              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 15)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Two Sahihs feature cards.
          SliverToBoxAdapter(
            child: FutureBuilder<List<HadithCollection>>(
              future: repo.collections(),
              builder: (context, snap) {
                final cols = snap.data ?? [];
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                  child: Row(
                    children: [
                      for (var i = 0; i < cols.length; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(
                          child: StaggerItem(
                            index: i,
                            onceKey: 'home-col-${cols[i].id}',
                            child: Pressable(
                              onTap: () => onOpenSahihs(cols[i].id),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.emeraldGlow,
                                      AppColors.emeraldGlow.withValues(alpha: 0.82),
                                    ],
                                    begin: Alignment.topRight,
                                    end: Alignment.bottomLeft,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const OrnamentTile(label: '✦', size: 40, color: Colors.white),
                                    const SizedBox(height: 12),
                                    Text(cols[i].nameAr,
                                        style: const TextStyle(
                                            fontFamily: AppFonts.serif,
                                            fontSize: 19,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white)),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${cols[i].totalRecords} حديثًا • ${cols[i].booksCount} كتابًا',
                                      style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.85)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
          // Hadith of the day (frosted card — Stitch).
          const SliverToBoxAdapter(child: SectionHeader(title: 'حديث اليوم')),
          SliverToBoxAdapter(
            child: FutureBuilder<Hadith?>(
              future: repo.hadithOfTheDay(),
              builder: (context, snap) {
                final h = snap.data;
                if (h == null) return const SizedBox(height: 8);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GlassSurface(
                    borderRadius: BorderRadius.circular(20),
                    padding: const EdgeInsets.all(6),
                    child: HadithCard(hadith: h, bookName: h.collectionNameAr),
                  ),
                );
              },
            ),
          ),
          // Continue listening — only when real progress exists (no fake data).
          SliverToBoxAdapter(child: _ContinueListening(stories: stories)),
          // Story categories grid.
          const SliverToBoxAdapter(child: SectionHeader(title: 'تصنيفات القصص')),
          SliverToBoxAdapter(
            child: FutureBuilder<List<Story>>(
              future: stories.load(),
              builder: (context, snap) {
                final all = snap.data ?? [];
                final cats = stories.categories;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.55,
                    ),
                    itemCount: cats.length,
                    itemBuilder: (context, i) {
                      final count = all.where((s) => s.category == cats[i].id).length;
                      return StaggerItem(
                        index: i,
                        onceKey: 'home-cat-${cats[i].id}',
                        child: SurfaceCard(
                          onTap: () => onOpenStories(cats[i].id),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(cats[i].name, style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 4),
                              Text('$count قصة',
                                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
          // New arrivals.
          const SliverToBoxAdapter(child: SectionHeader(title: 'وصل حديثًا')),
          SliverToBoxAdapter(
            child: FutureBuilder<List<Story>>(
              future: stories.load(),
              builder: (context, snap) {
                final all = [...(snap.data ?? [])]
                  ..sort((a, b) => (b.isReady ? 1 : 0).compareTo(a.isReady ? 1 : 0));
                final items = all.take(5).toList();
                return Column(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: StaggerItem(
                            index: i, onceKey: 'home-new-${items[i].id}', child: _NewArrivalRow(story: items[i])),
                      ),
                  ],
                );
              },
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

class _NewArrivalRow extends StatelessWidget {
  const _NewArrivalRow({required this.story});
  final Story story;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final row = SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: story.isReady
          ? () {
              AppScope.of(context).touchRecentStory(story.id);
              pushSpring(context, StoryReaderScreen(story: story));
            }
          : null,
      child: Row(
        children: [
          OrnamentTile(label: story.title.characters.first, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(story.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 2),
                Text(
                  '${story.categoryNameAr} • استماع ${story.listenMinutes} د',
                  style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (story.isReady)
            const Icon(Icons.play_circle_fill, color: AppColors.emeraldGlow, size: 28)
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.goldAccent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text('قريبًا',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.goldAccent)),
            ),
        ],
      ),
    );
    return row;
  }
}

class _ContinueListening extends StatelessWidget {
  const _ContinueListening({required this.stories});
  final StoryRepository stories;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final inProgress = state.listenProgress.entries
        .where((e) => (int.tryParse(e.value.split(':').last) ?? 0) > 0)
        .map((e) => e.key)
        .toList();
    if (inProgress.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<List<Story>>(
      future: stories.load(),
      builder: (context, snap) {
        final items = (snap.data ?? []).where((s) => inProgress.contains(s.id)).toList();
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'أكمل الاستماع'),
            SizedBox(
              height: 118,
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final s = items[i];
                  final resume = state.listenResume(s.id);
                  final total = s.listenMinutes * 60;
                  final remain = ((total - resume.seconds) / 60).ceil();
                  return Container(
                    width: 200,
                    margin: const EdgeInsets.only(left: 12),
                    child: SurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          const Spacer(),
                          LinearProgressIndicator(
                            value: total == 0 ? 0 : resume.seconds / total,
                            minHeight: 4,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          const SizedBox(height: 6),
                          Text('متبقٍ $remain دقيقة',
                              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
