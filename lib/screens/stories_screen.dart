import 'package:flutter/material.dart';
import '../data/story_repository.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../motion.dart';
import '../widgets/glass.dart';
import '../widgets/hadith_card.dart';
import 'story_reader_screen.dart';

/// Stitch screen 4 — Stories Library (مكتبة القصص).
/// Coming-soon stories are visibly badged and NON-tappable (no dead buttons).
class StoriesScreen extends StatefulWidget {
  const StoriesScreen({super.key, required this.stories, this.initialCategory});
  final StoryRepository stories;
  final String? initialCategory;

  @override
  State<StoriesScreen> createState() => StoriesScreenState();
}

class StoriesScreenState extends State<StoriesScreen> {
  String? _category; // null = الكل

  void openCategory(String? c) => setState(() => _category = c);

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = AppScope.of(context);
    final chips = <(String?, String)>[
      (null, 'الكل'),
      ('seerah', 'السيرة النبوية'),
      ('quran', 'قصص القرآن'),
      ('sahaba', 'الصحابة'),
      ('tabiin', 'التابعين'),
    ];
    return GlowBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Text('مكتبة القصص', style: Theme.of(context).textTheme.displayLarge),
            ),
            // Category chips (Stitch).
            SizedBox(
              height: 52,
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                itemCount: chips.length,
                itemBuilder: (context, i) {
                  final selected = _category == chips[i].$1;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Pressable(
                      onTap: () => setState(() => _category = chips[i].$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        curve: springCurve,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected ? scheme.primary : scheme.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Text(
                          chips[i].$2,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                            color: selected ? scheme.onPrimary : scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Story>>(
                future: widget.stories.byCategory(_category),
                builder: (context, snap) {
                  final items = snap.data ?? [];
                  return ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final s = items[i];
                      final isFav = state.favStories.contains(s.id);
                      final resume = state.listenResume(s.id);
                      return StaggerItem(
                        index: i.clamp(0, 10),
                        onceKey: 'story-${s.id}',
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: SurfaceCard(
                            padding: const EdgeInsets.all(14),
                            onTap: s.isReady
                                ? () {
                                    state.touchRecentStory(s.id);
                                    pushSpring(context, StoryReaderScreen(story: s));
                                  }
                                : null,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    OrnamentTile(label: s.title.characters.first, size: 52),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(s.title,
                                                    style: const TextStyle(
                                                        fontFamily: AppFonts.serif,
                                                        fontSize: 16.5,
                                                        fontWeight: FontWeight.w700)),
                                              ),
                                              if (s.episode != null)
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.goldAccent.withValues(alpha: 0.14),
                                                    borderRadius: BorderRadius.circular(999),
                                                  ),
                                                  child: Text('الحلقة ${s.episode}',
                                                      style: const TextStyle(
                                                          fontSize: 11.5,
                                                          fontWeight: FontWeight.w700,
                                                          color: AppColors.goldAccent)),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(s.summary,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              Icon(Icons.headphones_outlined, size: 15, color: scheme.onSurfaceVariant),
                                              const SizedBox(width: 3),
                                              Text('استماع ${s.listenMinutes} د',
                                                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                                              const SizedBox(width: 12),
                                              Icon(Icons.menu_book_outlined, size: 15, color: scheme.onSurfaceVariant),
                                              const SizedBox(width: 3),
                                              Text('قراءة ${s.readMinutes} د',
                                                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                                              const Spacer(),
                                              if (!s.isReady)
                                                const Text('قريبًا',
                                                    style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w700,
                                                        color: AppColors.goldAccent))
                                              else ...[
                                                Icon(
                                                  s.hasAudio ? Icons.download_done : Icons.lock_clock_outlined,
                                                  size: 18,
                                                  color: scheme.onSurfaceVariant,
                                                ),
                                                IconButton(
                                                  visualDensity: VisualDensity.compact,
                                                  tooltip: 'المفضلة',
                                                  onPressed: () => state.toggleFavStory(s.id),
                                                  icon: Icon(
                                                    isFav ? Icons.bookmark : Icons.bookmark_border,
                                                    size: 20,
                                                    color: isFav ? AppColors.goldAccent : scheme.onSurfaceVariant,
                                                  ),
                                                ),
                                                const Icon(Icons.play_circle_fill, color: AppColors.emeraldGlow, size: 26),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                // Seerah series progress (Stitch) — real progress only.
                                if (s.category == 'seerah' && resume.seconds > 0) ...[
                                  const SizedBox(height: 10),
                                  LinearProgressIndicator(
                                    value: (resume.seconds / (s.listenMinutes * 60)).clamp(0, 1),
                                    minHeight: 4,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
