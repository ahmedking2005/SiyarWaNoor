import 'package:flutter/material.dart';
import '../data/hadith_repository.dart';
import '../state/app_state.dart';
import '../motion.dart';
import '../widgets/glass.dart';
import '../widgets/hadith_card.dart';

/// Stitch screen 3 — Hadith Reader (قارئ الحديث):
/// chapter header, slim top progress bar, hadith cards, A-/A+ steppers,
/// floating glass prev/next chapter bar.
class HadithReaderScreen extends StatefulWidget {
  const HadithReaderScreen({super.key, required this.repo, required this.book, this.focusSeq});
  final HadithRepository repo;
  final HadithBook book;
  final String? focusSeq;

  @override
  State<HadithReaderScreen> createState() => _HadithReaderScreenState();
}

class _HadithReaderScreenState extends State<HadithReaderScreen> {
  final _scroll = ScrollController();

  /// Reading progress for the slim top bar ONLY. Driven by a notifier so a
  /// scroll tick rebuilds just the 3px bar — never the screen or the list.
  /// (Previously the listener called setState on every pixel; combined with
  /// the future-in-build below, every rebuild handed FutureBuilder a brand-new
  /// future, it dropped back to "waiting" with an empty list, the scroll
  /// extent collapsed to zero and the view snapped back to the top — Ahmed's
  /// "cannot scroll, jitters and fades" bug.)
  final ValueNotifier<double> _progress = ValueNotifier(0);

  /// The book's hadiths, loaded ONCE per screen instance — never created in
  /// build(). Repository queries are uncached, so a build()-created future
  /// is a new future (and a new DB query) on every single rebuild.
  late final Future<List<Hadith>> _hadithsFuture;

  List<HadithBook> _allBooks = [];

  @override
  void initState() {
    super.initState();
    _hadithsFuture = widget.repo.hadithsInBook(widget.book.collection, widget.book.bookNo);
    _scroll.addListener(() {
      if (!_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      _progress.value = max <= 0 ? 0 : (_scroll.offset / max).clamp(0, 1);
    });
    widget.repo.books(widget.book.collection).then((b) {
      if (mounted) setState(() => _allBooks = b);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppScope.of(context).touchRecentHadith('${widget.book.collection}:${widget.book.bookNo}');
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _progress.dispose();
    super.dispose();
  }

  HadithBook? get _prev {
    final i = _allBooks.indexWhere((b) => b.bookNo == widget.book.bookNo);
    return (i > 0) ? _allBooks[i - 1] : null;
  }

  HadithBook? get _next {
    final i = _allBooks.indexWhere((b) => b.bookNo == widget.book.bookNo);
    return (i >= 0 && i < _allBooks.length - 1) ? _allBooks[i + 1] : null;
  }

  void _openBook(HadithBook b) {
    Navigator.of(context).pushReplacement(
      SpringPageRoute(builder: (_) => HadithReaderScreen(repo: widget.repo, book: b)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_forward),
                          onPressed: () => Navigator.of(context).pop(),
                          tooltip: 'رجوع',
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(widget.book.collection == 'bukhari' ? 'صحيح البخاري' : 'صحيح مسلم',
                                  style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant)),
                              Text(widget.book.nameAr,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        // Font-size steppers A- / A+ (Stitch).
                        IconButton(
                          tooltip: 'تصغير الخط',
                          onPressed: () => state.update(() {
                            state.fontScale = (state.fontScale - 0.07).clamp(0.85, 1.35);
                          }),
                          icon: const Icon(Icons.text_decrease, size: 20),
                        ),
                        IconButton(
                          tooltip: 'تكبير الخط',
                          onPressed: () => state.update(() {
                            state.fontScale = (state.fontScale + 0.07).clamp(0.85, 1.35);
                          }),
                          icon: const Icon(Icons.text_increase, size: 20),
                        ),
                      ],
                    ),
                  ),
                  // Slim progress bar (Stitch) — rebuilt by the notifier alone.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: ValueListenableBuilder<double>(
                        valueListenable: _progress,
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 3,
                          backgroundColor: scheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: FutureBuilder<List<Hadith>>(
                      future: _hadithsFuture,
                      builder: (context, snap) {
                        final items = snap.data ?? [];
                        if (snap.connectionState != ConnectionState.done) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        // No entrance animation inside this list: it is the
                        // app's longest lazily-built list, and per-item
                        // fade/rise replays on recycling were half of the
                        // scroll jitter. The single scroll owner is this
                        // ListView; the floating prev/next bar is a sibling
                        // overlay and never competes for gestures.
                        return ListView.builder(
                          controller: _scroll,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(top: 6, bottom: 130),
                          itemCount: items.length,
                          itemBuilder: (context, i) =>
                              HadithCard(hadith: items[i], bookName: widget.book.nameAr),
                        );
                      },
                    ),
                  ),
                ],
              ),
              // Floating glass prev/next chapter bar (Stitch).
              Positioned(
                left: 18,
                right: 18,
                bottom: 16,
                child: GlassSurface(
                  borderRadius: BorderRadius.circular(999),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Pressable(
                          enabled: _prev != null,
                          onTap: () => _openBook(_prev!),
                          child: Opacity(
                            opacity: _prev == null ? 0.35 : 1,
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.skip_next, size: 19),
                                SizedBox(width: 4),
                                Text('الكتاب السابق', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Container(width: 1, height: 22, color: scheme.outlineVariant),
                      Expanded(
                        child: Pressable(
                          enabled: _next != null,
                          onTap: () => _openBook(_next!),
                          child: Opacity(
                            opacity: _next == null ? 0.35 : 1,
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('الكتاب التالي', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                                SizedBox(width: 4),
                                Icon(Icons.skip_previous, size: 19),
                              ],
                            ),
                          ),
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
