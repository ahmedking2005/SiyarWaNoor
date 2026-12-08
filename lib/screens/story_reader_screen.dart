import 'package:flutter/material.dart';
import '../audio/story_audio.dart';
import '../data/story_repository.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import 'player_screen.dart';

/// Stitch screen 5 — Story Reader (قارئ القصة):
/// ornament header, drop-cap opening, serif body with sub-headings, gold Quran
/// quote blocks, العِبرة box, المصادر box, persistent floating glass audio bar.
/// Audio narration files are produced in a later stage (voice pick pending):
/// until then the audio bar shows an honest, non-interactive production state.
class StoryReaderScreen extends StatelessWidget {
  const StoryReaderScreen({super.key, required this.story});
  final Story story;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = AppScope.of(context);
    final isFav = state.favStories.contains(story.id);
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_forward),
                            onPressed: () => Navigator.of(context).pop(),
                            tooltip: 'رجوع',
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.goldAccent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(story.categoryNameAr,
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.goldAccent)),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'المفضلة',
                            onPressed: () => state.toggleFavStory(story.id),
                            icon: Icon(isFav ? Icons.bookmark : Icons.bookmark_border,
                                color: isFav ? AppColors.goldAccent : scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Ornament header (Stitch).
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 10, 24, 4),
                      child: Column(
                        children: [
                          OrnamentTile(label: story.title.characters.first, size: 74),
                          const SizedBox(height: 14),
                          Text(
                            story.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontFamily: AppFonts.serif, fontSize: 25, fontWeight: FontWeight.w700, height: 1.5),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'قراءة ${story.readMinutes} دقائق • استماع ${story.listenMinutes} دقائق',
                            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var si = 0; si < story.sections.length; si++) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 18, bottom: 8),
                              child: Text(story.sections[si].heading,
                                  style: const TextStyle(
                                      fontFamily: AppFonts.serif,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.emeraldGlow)),
                            ),
                            for (var pi = 0; pi < story.sections[si].paragraphs.length; pi++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Text(
                                  story.sections[si].paragraphs[pi],
                                  style: TextStyle(
                                    fontFamily: AppFonts.serif,
                                    fontSize: 18.5 * state.fontScale,
                                    height: 1.95,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                            if (story.sections[si].quoteText != null)
                              Container(
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.goldSoft.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.goldAccent.withValues(alpha: 0.4)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(story.sections[si].quoteText!,
                                        style: TextStyle(
                                            fontFamily: AppFonts.serif,
                                            fontSize: 18 * state.fontScale,
                                            height: 1.9,
                                            color: const Color(0xFF4A3500))),
                                    const SizedBox(height: 6),
                                    Text(story.sections[si].quoteSource ?? '',
                                        style: const TextStyle(
                                            fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.goldAccent)),
                                  ],
                                ),
                              ),
                          ],
                          // العِبرة (Stitch).
                          if (story.lessons.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: scheme.primary.withValues(alpha: 0.25)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('العِبرة',
                                      style: TextStyle(
                                          fontFamily: AppFonts.serif, fontSize: 19, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 8),
                                  for (final l in story.lessons)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('•  ', style: TextStyle(fontWeight: FontWeight.w700)),
                                          Expanded(
                                            child: Text(l,
                                                style: TextStyle(fontSize: 15.5, height: 1.7, color: scheme.onSurface)),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                          // المصادر (Stitch).
                          if (story.sources.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: scheme.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: scheme.outlineVariant),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('المصادر',
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 6),
                                  for (final s in story.sources)
                                    Text('• $s',
                                        style: TextStyle(fontSize: 13.5, height: 1.7, color: scheme.onSurfaceVariant)),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 130),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              // Persistent floating glass AUDIO BAR (Stitch screen 5).
              Positioned(
                left: 18,
                right: 18,
                bottom: 16,
                child: GlassSurface(
                  borderRadius: BorderRadius.circular(999),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: story.hasAudio
                      ? _LiveAudioBar(story: story)
                      : Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: scheme.surfaceContainerHighest,
                              ),
                              child: Icon(Icons.hourglass_top, size: 20, color: scheme.onSurfaceVariant),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(story.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                                  Text('التعليق الصوتي قيد الإنتاج بصوت التطبيق الخاص',
                                      style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant)),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Live bar shown only when the story's narration is published:
/// tapping expands the full player (Stitch screen 6) and, when the narration
/// has been downloaded, starts playback from the LOCAL file at the saved
/// resume position (playback always prefers the local file).
class _LiveAudioBar extends StatelessWidget {
  const _LiveAudioBar({required this.story});
  final Story story;

  Future<void> _open(BuildContext context) async {
    final handler = activeHandler;
    final local = await StoryAudioStore.localFile(story.id);
    if (local != null && handler != null && handler.loadedStoryId != story.id && context.mounted) {
      final resume = AppScope.of(context).listenResume(story.id);
      await handler.playStory(
        storyId: story.id,
        title: story.title,
        category: story.categoryNameAr,
        files: [local.path],
        chapterTitles: [story.title],
        initialPosition: Duration(seconds: resume.seconds),
      );
    }
    if (context.mounted) showPlayerSheet(context, story);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _open(context),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.emeraldGlow),
            child: const Icon(Icons.play_arrow, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(story.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
          ),
          const Icon(Icons.expand_less),
        ],
      ),
    );
  }
}
