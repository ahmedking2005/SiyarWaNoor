import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class HadithCollection {
  const HadithCollection({
    required this.id,
    required this.nameAr,
    required this.authorAr,
    required this.totalRecords,
    required this.booksCount,
  });
  final String id;
  final String nameAr;
  final String authorAr;
  final int totalRecords;
  final int booksCount;

  factory HadithCollection.fromRow(Map<String, Object?> r) => HadithCollection(
        id: r['id'] as String,
        nameAr: r['name_ar'] as String,
        authorAr: r['author_ar'] as String,
        totalRecords: r['total_records'] as int,
        booksCount: r['books_count'] as int,
      );
}

class HadithBook {
  const HadithBook({
    required this.collection,
    required this.bookNo,
    required this.nameAr,
    required this.nameEn,
    required this.hadithCount,
  });
  final String collection;
  final int bookNo;
  final String nameAr;
  final String nameEn;
  final int hadithCount;

  factory HadithBook.fromRow(Map<String, Object?> r) => HadithBook(
        collection: r['collection'] as String,
        bookNo: r['book_no'] as int,
        nameAr: r['name_ar'] as String,
        nameEn: r['name_en'] as String,
        hadithCount: r['hadith_count'] as int,
      );
}

class Hadith {
  const Hadith({
    required this.id,
    required this.collection,
    required this.bookNo,
    required this.seqNo,
    required this.refNo,
    required this.text,
    required this.textMissing,
  });
  final int id;
  final String collection;
  final int bookNo;
  final String seqNo;
  final String? refNo;
  final String text;
  final bool textMissing;

  /// Display number: Muslim shows the Abd al-Baqi / sunnah.com reference FIRST
  /// (dual-numbering rule from research.md); Bukhari ref == seq.
  String get displayNo => refNo ?? seqNo;
  String get collectionNameAr => collection == 'bukhari' ? 'صحيح البخاري' : 'صحيح مسلم';
  String get favKey => '$collection:$seqNo';

  factory Hadith.fromRow(Map<String, Object?> r) => Hadith(
        id: r['id'] as int,
        collection: r['collection'] as String,
        bookNo: r['book_no'] as int,
        seqNo: r['seq_no'] as String,
        refNo: r['ref_no'] as String?,
        text: r['text'] as String,
        textMissing: (r['text_missing'] as int) == 1,
      );
}

/// Arabic search normalisation — MUST stay in sync with tools/build_hadith_db.py:
/// strip diacritics/tatweel, unify alef/ya/ta-marbuta forms.
String normalizeArabic(String s) {
  var out = s.replaceAll(RegExp(r'[ً-ٰٓـ]'), '');
  out = out
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي');
  return out.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Strip diacritics only (for the "hide tashkeel" reading setting).
String stripDiacritics(String s) => s.replaceAll(RegExp(r'[ً-ٰٓـ]'), '');

class HadithRepository {
  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'hadith.db'));
    if (!await file.exists()) {
      final bytes = await rootBundle.load('assets/db/hadith.db');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
    }
    _db = await openDatabase(file.path, readOnly: true);
    return _db!;
  }

  Future<List<HadithCollection>> collections() async {
    final d = await db;
    final rows = await d.query('collections');
    return rows.map(HadithCollection.fromRow).toList();
  }

  Future<List<HadithBook>> books(String collection) async {
    final d = await db;
    final rows = await d.query(
      'books',
      where: 'collection = ?',
      whereArgs: [collection],
      orderBy: 'book_no ASC',
    );
    return rows.map(HadithBook.fromRow).toList();
  }

  Future<HadithBook?> book(String collection, int bookNo) async {
    final d = await db;
    final rows = await d.query(
      'books',
      where: 'collection = ? AND book_no = ?',
      whereArgs: [collection, bookNo],
      limit: 1,
    );
    return rows.isEmpty ? null : HadithBook.fromRow(rows.first);
  }

  Future<List<Hadith>> hadithsInBook(String collection, int bookNo) async {
    final d = await db;
    final rows = await d.query(
      'hadiths',
      where: 'collection = ? AND book_no = ?',
      whereArgs: [collection, bookNo],
      orderBy: 'id ASC',
    );
    return rows.map(Hadith.fromRow).toList();
  }

  Future<Hadith?> byKey(String collection, String seqNo) async {
    final d = await db;
    final rows = await d.query(
      'hadiths',
      where: 'collection = ? AND seq_no = ?',
      whereArgs: [collection, seqNo],
      limit: 1,
    );
    return rows.isEmpty ? null : Hadith.fromRow(rows.first);
  }

  /// FTS5 search over the normalised index; returns up to [limit] matches.
  Future<List<Hadith>> search(String rawQuery, {int limit = 60}) async {
    final q = normalizeArabic(rawQuery);
    if (q.isEmpty) return [];
    final terms = q.split(' ').where((t) => t.isNotEmpty).toList();
    if (terms.isEmpty) return [];
    final match = terms.map((t) => '"${t.replaceAll('"', '')}"').join(' ');
    final d = await db;
    final rows = await d.rawQuery(
      'SELECT h.* FROM hadiths_fts f JOIN hadiths h ON h.id = f.rowid '
      'WHERE hadiths_fts MATCH ? ORDER BY rank LIMIT ?',
      [match, limit],
    );
    return rows.map(Hadith.fromRow).toList();
  }

  /// Deterministic hadith of the day from a curated set of well-known numbers.
  Future<Hadith?> hadithOfTheDay() async {
    const picks = <(String, String)>[
      ('bukhari', '1'), ('bukhari', '6018'), ('bukhari', '13'), ('bukhari', '52'),
      ('bukhari', '2442'), ('bukhari', '7563'), ('muslim', '223'), ('muslim', '2699'),
      ('muslim', '2564'), ('muslim', '35'),
    ];
    final now = DateTime.now();
    final idx = (now.year * 372 + now.month * 31 + now.day) % picks.length;
    return byKey(picks[idx].$1, picks[idx].$2);
  }
}
