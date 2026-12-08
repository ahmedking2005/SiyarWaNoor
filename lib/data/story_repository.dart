import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class StorySection {
  const StorySection({required this.heading, required this.paragraphs, this.quoteText, this.quoteSource});
  final String heading;
  final List<String> paragraphs;
  final String? quoteText;
  final String? quoteSource;

  factory StorySection.fromJson(Map<String, dynamic> j) => StorySection(
        heading: j['heading'] as String,
        paragraphs: (j['paragraphs'] as List).cast<String>(),
        quoteText: (j['quote'] as Map<String, dynamic>?)?['text'] as String?,
        quoteSource: (j['quote'] as Map<String, dynamic>?)?['source'] as String?,
      );
}

class Story {
  const Story({
    required this.id,
    required this.category,
    required this.title,
    required this.summary,
    required this.status,
    required this.audioStatus,
    required this.readMinutes,
    required this.listenMinutes,
    this.episode,
    this.hero,
    this.sections = const [],
    this.lessons = const [],
    this.sources = const [],
  });
  final String id;
  final String category;
  final String title;
  final String summary;
  final String status; // ready | coming_soon
  final String audioStatus; // pending_production | ready | downloaded
  final int readMinutes;
  final int listenMinutes;
  final int? episode;
  final String? hero;
  final List<StorySection> sections;
  final List<String> lessons;
  final List<String> sources;

  bool get isReady => status == 'ready';
  bool get hasAudio => audioStatus == 'ready' || audioStatus == 'downloaded';
  String get categoryNameAr => switch (category) {
        'seerah' => 'السيرة النبوية',
        'quran' => 'قصص من القرآن',
        'sahaba' => 'قصص الصحابة',
        _ => 'قصص التابعين',
      };

  factory Story.fromJson(Map<String, dynamic> j) => Story(
        id: j['id'] as String,
        category: j['category'] as String,
        title: j['title'] as String,
        summary: j['summary'] as String,
        status: j['status'] as String,
        audioStatus: j['audio_status'] as String,
        readMinutes: j['read_minutes'] as int,
        listenMinutes: j['listen_minutes'] as int,
        episode: j['episode'] as int?,
        hero: j['hero'] as String?,
        sections: ((j['sections'] as List?) ?? [])
            .map((e) => StorySection.fromJson(e as Map<String, dynamic>))
            .toList(),
        lessons: ((j['lessons'] as List?) ?? []).cast<String>(),
        sources: ((j['sources'] as List?) ?? []).cast<String>(),
      );
}

class StoryCategory {
  const StoryCategory({required this.id, required this.name});
  final String id;
  final String name;
}

class StoryRepository {
  List<Story>? _cache;
  List<StoryCategory> categories = const [];

  Future<List<Story>> load() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/data/stories.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    categories = (data['categories'] as List)
        .map((e) => StoryCategory(id: e['id'] as String, name: e['name'] as String))
        .toList();
    _cache = (data['stories'] as List)
        .map((e) => Story.fromJson(e as Map<String, dynamic>))
        .toList();
    return _cache!;
  }

  Future<List<Story>> byCategory(String? category) async {
    final all = await load();
    if (category == null) return all;
    return all.where((s) => s.category == category).toList();
  }

  Future<int> countFor(String category) async =>
      (await load()).where((s) => s.category == category).length;

  List<Story> searchLocal(List<Story> all, String q) {
    final n = q.trim();
    if (n.isEmpty) return [];
    return all
        .where((s) => s.title.contains(n) || s.summary.contains(n))
        .toList();
  }
}
