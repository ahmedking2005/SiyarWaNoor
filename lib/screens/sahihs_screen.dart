import 'package:flutter/material.dart';
import '../data/hadith_repository.dart';
import '../theme.dart';
import '../motion.dart';
import '../widgets/glass.dart';
import 'hadith_reader_screen.dart';
import 'search_screen.dart';
import '../data/story_repository.dart';

/// Stitch screen 2 — The Two Sahihs (الصحيحان).
class SahihsScreen extends StatefulWidget {
  const SahihsScreen({super.key, required this.repo, required this.stories, this.initialCollection});
  final HadithRepository repo;
  final StoryRepository stories;
  final String? initialCollection;

  @override
  State<SahihsScreen> createState() => SahihsScreenState();
}

class SahihsScreenState extends State<SahihsScreen> {
  int _tab = 0; // 0 = bukhari, 1 = muslim
  String _filter = '';

  void openCollection(String collection) {
    setState(() => _tab = collection == 'muslim' ? 1 : 0);
  }

  String get _collection => _tab == 0 ? 'bukhari' : 'muslim';

  @override
  void initState() {
    super.initState();
    if (widget.initialCollection != null) {
      _tab = widget.initialCollection == 'muslim' ? 1 : 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlowBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Text('الصحيحان', style: Theme.of(context).textTheme.displayLarge),
            ),
            // Two book cards (Stitch).
            FutureBuilder<List<HadithCollection>>(
              future: widget.repo.collections(),
              builder: (context, snap) {
                final cols = snap.data ?? [];
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Row(
                    children: [
                      for (var i = 0; i < cols.length; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(
                          child: Pressable(
                            onTap: () => setState(() => _tab = i),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                color: _tab == i ? AppColors.emeraldGlow : scheme.surface,
                                border: Border.all(color: scheme.outlineVariant),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(cols[i].nameAr,
                                      style: TextStyle(
                                          fontFamily: AppFonts.serif,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: _tab == i ? Colors.white : scheme.onSurface)),
                                  const SizedBox(height: 2),
                                  Text('${cols[i].booksCount} كتابًا',
                                      style: TextStyle(
                                          fontSize: 12.5,
                                          color: _tab == i
                                              ? Colors.white.withValues(alpha: 0.85)
                                              : scheme.onSurfaceVariant)),
                                ],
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: GlassSegmented(
                labels: const ['البخاري', 'مسلم'],
                index: _tab,
                onSelect: (i) => setState(() => _tab = i),
              ),
            ),
            // Sticky mini search (Stitch): filters books, or jumps by hadith number.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'ابحث برقم الحديث أو كلمة…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: scheme.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                onChanged: (v) => setState(() => _filter = v.trim()),
                onSubmitted: (v) {
                  final q = v.trim();
                  if (q.isEmpty) return;
                  if (int.tryParse(q) != null) {
                    _jumpToNumber(q);
                  } else {
                    pushSpring(context, SearchScreen(repo: widget.repo, stories: widget.stories, initialQuery: q));
                  }
                },
              ),
            ),
            Expanded(
              child: FutureBuilder<List<HadithBook>>(
                future: widget.repo.books(_collection),
                builder: (context, snap) {
                  final books = (snap.data ?? [])
                      .where((b) => _filter.isEmpty || b.nameAr.contains(_filter))
                      .toList();
                  return ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                    itemCount: books.length,
                    itemBuilder: (context, i) {
                      final b = books[i];
                      return StaggerItem(
                        index: i.clamp(0, 12),
                        onceKey: 'book-${b.collection}-${b.bookNo}',
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Pressable(
                            onTap: () => pushSpring(
                              context,
                              HadithReaderScreen(repo: widget.repo, book: b),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                              decoration: BoxDecoration(
                                color: scheme.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: scheme.outlineVariant),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.goldAccent.withValues(alpha: 0.14),
                                    ),
                                    child: Center(
                                      child: Text('${b.bookNo}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700, color: AppColors.goldAccent, fontSize: 13.5)),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(b.nameAr,
                                        style: const TextStyle(
                                            fontFamily: AppFonts.serif, fontSize: 16.5, fontWeight: FontWeight.w600)),
                                  ),
                                  Text('${b.hadithCount}',
                                      style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant)),
                                  Icon(Icons.chevron_right, size: 18, color: scheme.onSurfaceVariant),
                                ],
                              ),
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

  Future<void> _jumpToNumber(String num) async {
    final h = await widget.repo.byKey(_collection, num);
    if (!mounted || h == null) return;
    final book = await widget.repo.book(_collection, h.bookNo);
    if (!mounted || book == null) return;
    pushSpring(context, HadithReaderScreen(repo: widget.repo, book: book, focusSeq: h.seqNo));
  }
}
