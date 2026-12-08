import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide settings + favorites + recents, persisted with SharedPreferences.
/// Mirrors the Stitch Settings screen (screen 9) controls 1:1.
class AppState extends ChangeNotifier {
  SharedPreferences? _prefs;

  // Settings (Stitch screen 9)
  bool showDiacritics = true;
  ThemeMode themeMode = ThemeMode.system;
  double fontScale = 1.0; // reading font size slider (0.85–1.35)
  bool wifiOnlyDownloads = true;
  bool highAudioQuality = false;

  // Favorites: hadith keys "collection:seqNo", story ids.
  Set<String> favHadith = {};
  Set<String> favStories = {};
  List<String> recentSearches = [];
  // Listening resume: storyId -> "chapterIndex:seconds"
  Map<String, String> listenProgress = {};
  // Reading recents: most-recent-first story ids + hadith keys opened.
  List<String> recentStories = [];
  List<String> recentHadith = [];

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    showDiacritics = p.getBool('showDiacritics') ?? true;
    fontScale = p.getDouble('fontScale') ?? 1.0;
    wifiOnlyDownloads = p.getBool('wifiOnly') ?? true;
    highAudioQuality = p.getBool('hqAudio') ?? false;
    themeMode = switch (p.getString('themeMode')) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    favHadith = (p.getStringList('favHadith') ?? []).toSet();
    favStories = (p.getStringList('favStories') ?? []).toSet();
    recentSearches = p.getStringList('recentSearches') ?? [];
    recentStories = p.getStringList('recentStories') ?? [];
    recentHadith = p.getStringList('recentHadith') ?? [];
    listenProgress = {
      for (final e in (p.getStringList('listenProgress') ?? []))
        if (e.contains('=')) e.split('=').first: e.split('=').last,
    };
    notifyListeners();
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setBool('showDiacritics', showDiacritics);
    await p.setDouble('fontScale', fontScale);
    await p.setBool('wifiOnly', wifiOnlyDownloads);
    await p.setBool('hqAudio', highAudioQuality);
    await p.setString('themeMode', themeMode.name);
    await p.setStringList('favHadith', favHadith.toList());
    await p.setStringList('favStories', favStories.toList());
    await p.setStringList('recentSearches', recentSearches);
    await p.setStringList('recentStories', recentStories);
    await p.setStringList('recentHadith', recentHadith);
    await p.setStringList(
      'listenProgress',
      listenProgress.entries.map((e) => '${e.key}=${e.value}').toList(),
    );
  }

  void update(VoidCallback fn) {
    fn();
    notifyListeners();
    _save();
  }

  void toggleFavHadith(String key) => update(() {
        favHadith.contains(key) ? favHadith.remove(key) : favHadith.add(key);
      });

  void toggleFavStory(String id) => update(() {
        favStories.contains(id) ? favStories.remove(id) : favStories.add(id);
      });

  void addRecentSearch(String q) => update(() {
        recentSearches = [q, ...recentSearches.where((e) => e != q)].take(8).toList();
      });

  void touchRecentStory(String id) => update(() {
        recentStories = [id, ...recentStories.where((e) => e != id)].take(10).toList();
      });

  void touchRecentHadith(String key) => update(() {
        recentHadith = [key, ...recentHadith.where((e) => e != key)].take(10).toList();
      });

  void saveListenProgress(String storyId, int chapter, int seconds) {
    listenProgress[storyId] = '$chapter:$seconds';
    _save();
  }

  ({int chapter, int seconds}) listenResume(String storyId) {
    final v = listenProgress[storyId];
    if (v == null) return (chapter: 0, seconds: 0);
    final parts = v.split(':');
    return (chapter: int.tryParse(parts.first) ?? 0, seconds: int.tryParse(parts.last) ?? 0);
  }
}

/// Simple scope so screens can reach the single AppState instance.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
