import 'package:flutter/material.dart';
import '../data/hadith_repository.dart';
import '../data/story_repository.dart';
import '../state/app_state.dart';
import '../motion.dart';
import '../widgets/glass.dart';
import '../widgets/hadith_card.dart';
import 'hadith_reader_screen.dart';
import 'story_reader_screen.dart';

/// Stitch screen 7 — Search (البحث): one field, two labelled result sections
/// (من الأحاديث / من القصص), recent searches, hint chips, ornament empty state.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.repo, required this.stories, this.initialQuery});
  final HadithRepository repo;
  final StoryRepository stories;
  final String? initialQuery;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _controller;
  List<Hadith> _hadithResults = [];
  List<Story> _storyResults = [];
  bool _searched = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery ?? '');
    if ((widget.initialQuery ?? '').isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run(widget.initialQuery!));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run(String q) async {
    final query = q.trim();
    if (query.isEmpty) return;
    setState(() => _loading = true);
    AppScope.of(context).addRecentSearch(query);
    final hadiths = await widget.repo.search(query);
    final allStories = await widget.stories.load();
    final stories = widget.stories.searchLocal(allStories, query);
    if (!mounted) return;
    setState(() {
      _hadithResults = hadiths;
      _storyResults = stories;
      _searched = true;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = AppScope.of(context);
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(icon: const Icon(Icons.arrow_forward), onPressed: () => Navigator.pop(context)),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        autofocus: widget.initialQuery == null,
                        textInputAction: TextInputAction.search,
                        onSubmitted: _run,
                        decoration: InputDecoration(
                          hintText: 'ابحث في الأحاديث والقصص…',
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
                      ),
                    ),
                  ],
                ),
              ),
              if (!_searched) ...[
                if (state.recentSearches.isNotEmpty) ...[
                  const SectionHeader(title: 'عمليات بحث سابقة'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final r in state.recentSearches)
                          Pressable(
                            onTap: () {
                              _controller.text = r;
                              _run(r);
                            },
                            child: Chip(label: Text(r), avatar: const Icon(Icons.history, size: 16)),
                          ),
                      ],
                    ),
                  ),
                ],
                const SectionHeader(title: 'جرّب مثلًا'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final hint in const ['الصبر', 'بر الوالدين', 'الغار', 'النية', 'الرحمة'])
                        Pressable(
                          onTap: () {
                            _controller.text = hint;
                            _run(hint);
                          },
                          child: Chip(label: Text(hint)),
                        ),
                    ],
                  ),
                ),
              ],
              if (_loading) const Expanded(child: Center(child: CircularProgressIndicator())),
              if (_searched && !_loading)
                Expanded(
                  child: (_hadithResults.isEmpty && _storyResults.isEmpty)
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const OrnamentTile(label: '✦', size: 72),
                              const SizedBox(height: 14),
                              Text('لا نتائج — جرّب كلمة أخرى',
                                  style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant)),
                            ],
                          ),
                        )
                      : ListView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 40),
                          children: [
                            if (_storyResults.isNotEmpty) ...[
                              const SectionHeader(title: 'من القصص'),
                              for (final s in _storyResults)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                  child: SurfaceCard(
                                    onTap: s.isReady
                                        ? () => pushSpring(context, StoryReaderScreen(story: s))
                                        : null,
                                    child: Row(
                                      children: [
                                        OrnamentTile(label: s.title.characters.first, size: 44),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(s.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                                              Text(s.categoryNameAr,
                                                  style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant)),
                                            ],
                                          ),
                                        ),
                                        if (!s.isReady)
                                          const Text('قريبًا',
                                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFB8860B))),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                            if (_hadithResults.isNotEmpty) ...[
                              const SectionHeader(title: 'من الأحاديث'),
                              for (final h in _hadithResults)
                                Pressable(
                                  onTap: () async {
                                    final book = await widget.repo.book(h.collection, h.bookNo);
                                    if (book != null && context.mounted) {
                                      pushSpring(context, HadithReaderScreen(repo: widget.repo, book: book, focusSeq: h.seqNo));
                                    }
                                  },
                                  child: HadithCard(hadith: h, bookName: h.collectionNameAr),
                                ),
                            ],
                          ],
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
