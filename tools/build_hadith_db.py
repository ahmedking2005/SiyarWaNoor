#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Siyar wa Noor — hadith data pipeline.
Source: fawazahmed0/hadith-api (The Unlicense) via jsDelivr CDN, pinned @1 branch snapshot
downloaded 2026-12-08 into tools/data_raw/.
Converts ara-bukhari / ara-muslim editions into a SQLite DB with FTS5 search.

Rules enforced here (from research.md):
- Bukhari hadith key is TEXT (fractional numbers like 402.2 exist in the wider dataset).
- Muslim stores BOTH numbers: sequential (hadithnumber 1..7563) and reference
  (arabicnumber = Abd al-Baqi / sunnah.com numbering, max 3033.x). UI displays reference first.
- Arabic book names: the CDN Arabic editions ship English section names only, so the
  standard Arabic book titles (public-domain classical titles) are mapped here by section no.
- Search normalisation happens ONLY in the FTS index (strip diacritics/tatweel, unify
  alef/ya/ta-marbuta); the displayed text keeps the original vocalised text untouched.
"""
import json, re, sqlite3, sys, os

RAW = os.path.join(os.path.dirname(__file__), 'data_raw')
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'db', 'hadith.db')

BUKHARI_AR = {
    1: "كتاب بدء الوحي", 2: "كتاب الإيمان", 3: "كتاب العلم", 4: "كتاب الوضوء",
    5: "كتاب الغسل", 6: "كتاب الحيض", 7: "كتاب التيمم", 8: "كتاب الصلاة",
    9: "كتاب مواقيت الصلاة", 10: "كتاب الأذان", 11: "كتاب الجمعة", 12: "كتاب صلاة الخوف",
    13: "كتاب العيدين", 14: "كتاب الوتر", 15: "كتاب الاستسقاء", 16: "كتاب الكسوف",
    17: "كتاب سجود القرآن", 18: "كتاب تقصير الصلاة", 19: "كتاب التهجد",
    20: "كتاب فضل الصلاة في مسجد مكة والمدينة", 21: "كتاب العمل في الصلاة",
    22: "كتاب السهو", 23: "كتاب الجنائز", 24: "كتاب الزكاة", 25: "كتاب الحج",
    26: "كتاب العمرة", 27: "كتاب المحصر", 28: "كتاب جزاء الصيد", 29: "كتاب فضائل المدينة",
    30: "كتاب الصوم", 31: "كتاب صلاة التراويح", 32: "كتاب فضل ليلة القدر",
    33: "كتاب الاعتكاف", 34: "كتاب البيوع", 35: "كتاب السلم", 36: "كتاب الشفعة",
    37: "كتاب الإجارة", 38: "كتاب الحوالات", 39: "كتاب الكفالة", 40: "كتاب الوكالة",
    41: "كتاب المزارعة", 42: "كتاب المساقاة", 43: "كتاب الاستقراض وأداء الديون والحجر والتفليس",
    44: "كتاب الخصومات", 45: "كتاب اللقطة", 46: "كتاب المظالم والغصب", 47: "كتاب الشركة",
    48: "كتاب الرهن", 49: "كتاب العتق", 50: "كتاب المكاتب", 51: "كتاب الهبة",
    52: "كتاب الشهادات", 53: "كتاب الصلح", 54: "كتاب الشروط", 55: "كتاب الوصايا",
    56: "كتاب الجهاد والسير", 57: "كتاب فرض الخمس", 58: "كتاب الجزية والموادعة",
    59: "كتاب بدء الخلق", 60: "كتاب أحاديث الأنبياء", 61: "كتاب المناقب",
    62: "كتاب فضائل أصحاب النبي ﷺ", 63: "كتاب مناقب الأنصار", 64: "كتاب المغازي",
    65: "كتاب التفسير", 66: "كتاب فضائل القرآن", 67: "كتاب النكاح", 68: "كتاب الطلاق",
    69: "كتاب النفقات", 70: "كتاب الأطعمة", 71: "كتاب العقيقة", 72: "كتاب الذبائح والصيد",
    73: "كتاب الأضاحي", 74: "كتاب الأشربة", 75: "كتاب المرضى", 76: "كتاب الطب",
    77: "كتاب اللباس", 78: "كتاب الأدب", 79: "كتاب الاستئذان", 80: "كتاب الدعوات",
    81: "كتاب الرقاق", 82: "كتاب القدر", 83: "كتاب الأيمان والنذور",
    84: "كتاب كفارات الأيمان", 85: "كتاب الفرائض", 86: "كتاب الحدود", 87: "كتاب الديات",
    88: "كتاب استتابة المرتدين والمعاندين وقتالهم", 89: "كتاب الإكراه", 90: "كتاب الحيل",
    91: "كتاب التعبير", 92: "كتاب الفتن", 93: "كتاب الأحكام", 94: "كتاب التمني",
    95: "كتاب أخبار الآحاد", 96: "كتاب الاعتصام بالكتاب والسنة", 97: "كتاب التوحيد",
}

MUSLIM_AR = {
    0: "المقدمة", 1: "كتاب الإيمان", 2: "كتاب الطهارة", 3: "كتاب الحيض", 4: "كتاب الصلاة",
    5: "كتاب المساجد ومواضع الصلاة", 6: "كتاب صلاة المسافرين وقصرها", 7: "كتاب الجمعة",
    8: "كتاب صلاة العيدين", 9: "كتاب صلاة الاستسقاء", 10: "كتاب الكسوف",
    11: "كتاب الجنائز", 12: "كتاب الزكاة", 13: "كتاب الصيام", 14: "كتاب الاعتكاف",
    15: "كتاب الحج", 16: "كتاب النكاح", 17: "كتاب الرضاع", 18: "كتاب الطلاق",
    19: "كتاب اللعان", 20: "كتاب العتق", 21: "كتاب البيوع", 22: "كتاب المساقاة",
    23: "كتاب الفرائض", 24: "كتاب الهبات", 25: "كتاب الوصية", 26: "كتاب النذر",
    27: "كتاب الأيمان", 28: "كتاب القسامة والمحاربين والقصاص والديات", 29: "كتاب الحدود",
    30: "كتاب الأقضية", 31: "كتاب اللقطة", 32: "كتاب الجهاد والسير", 33: "كتاب الإمارة",
    34: "كتاب الصيد والذبائح وما يؤكل من الحيوان", 35: "كتاب الأضاحي", 36: "كتاب الأشربة",
    37: "كتاب اللباس والزينة", 38: "كتاب الآداب", 39: "كتاب السلام",
    40: "كتاب الألفاظ من الأدب وغيرها", 41: "كتاب الشعر", 42: "كتاب الرؤيا",
    43: "كتاب الفضائل", 44: "كتاب فضائل الصحابة رضي الله تعالى عنهم",
    45: "كتاب البر والصلة والآداب", 46: "كتاب القدر", 47: "كتاب العلم",
    48: "كتاب الذكر والدعاء والتوبة والاستغفار", 49: "كتاب الرقاق", 50: "كتاب التوبة",
    51: "كتاب صفات المنافقين وأحكامهم", 52: "كتاب صفة القيامة والجنة والنار",
    53: "كتاب الجنة وصفة نعيمها وأهلها", 54: "كتاب الفتن وأشراط الساعة",
    55: "كتاب الزهد والرقائق", 56: "كتاب التفسير",
}

DIACRITICS = re.compile(r'[\u064B-\u0652\u0670\u0640]')
def normalize(s: str) -> str:
    s = DIACRITICS.sub('', s or '')
    s = s.replace('أ', 'ا').replace('إ', 'ا').replace('آ', 'ا')
    s = s.replace('ى', 'ي').replace('ة', 'ه').replace('ؤ', 'و').replace('ئ', 'ي')
    return re.sub(r'\s+', ' ', s).strip()

def load(name):
    with open(os.path.join(RAW, f'{name}.min.json'), encoding='utf-8') as f:
        return json.load(f)

def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    if os.path.exists(OUT):
        os.remove(OUT)
    db = sqlite3.connect(OUT)
    c = db.cursor()
    c.executescript('''
    CREATE TABLE collections(id TEXT PRIMARY KEY, name_ar TEXT, author_ar TEXT,
        total_records INTEGER, books_count INTEGER);
    CREATE TABLE books(collection TEXT, book_no INTEGER, name_ar TEXT, name_en TEXT,
        hadith_count INTEGER, PRIMARY KEY(collection, book_no));
    CREATE TABLE hadiths(id INTEGER PRIMARY KEY AUTOINCREMENT, collection TEXT,
        book_no INTEGER, seq_no TEXT, ref_no TEXT, text TEXT, text_missing INTEGER DEFAULT 0);
    CREATE INDEX idx_hadiths_coll_book ON hadiths(collection, book_no);
    CREATE VIRTUAL TABLE hadiths_fts USING fts5(text_norm, content='hadiths', content_rowid='id');
    CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);
    ''')
    jobs = [
        ('bukhari', 'ara-bukhari', 'صحيح البخاري', 'الإمام محمد بن إسماعيل البخاري', BUKHARI_AR),
        ('muslim', 'ara-muslim', 'صحيح مسلم', 'الإمام مسلم بن الحجاج النيسابوري', MUSLIM_AR),
    ]
    report = {}
    for coll, fname, name_ar, author_ar, ar_names in jobs:
        d = load(fname)
        sections = d['metadata']['sections']
        hadiths = d['hadiths']
        counts = {}
        rows = []
        for h in hadiths:
            book_no = h.get('reference', {}).get('book', 0)
            counts[book_no] = counts.get(book_no, 0) + 1
            text = (h.get('text') or '').strip()
            seq = str(h.get('hadithnumber'))
            ref = h.get('arabicnumber')
            ref = str(ref) if ref is not None else None
            rows.append((coll, book_no, seq, ref, text, 0 if text else 1))
        c.executemany(
            'INSERT INTO hadiths(collection,book_no,seq_no,ref_no,text,text_missing) VALUES(?,?,?,?,?,?)', rows)
        for bno, cnt in sorted(counts.items()):
            if bno == 0 and coll == 'bukhari':
                continue  # Bukhari section 0 is an empty heading in the source, not a book
            c.execute('INSERT INTO books VALUES(?,?,?,?,?)',
                      (coll, bno, ar_names.get(bno, sections.get(str(bno), '')),
                       sections.get(str(bno), ''), cnt))
        book_total = sum(1 for b in counts if not (coll == 'bukhari' and b == 0))
        c.execute('INSERT INTO collections VALUES(?,?,?,?,?)',
                  (coll, name_ar, author_ar, len(hadiths), book_total))
        report[coll] = {'records': len(hadiths), 'books': book_total,
                        'empty_text': sum(r[5] for r in rows)}
    # Fill FTS with Python-side normalisation (SQLite has no Arabic normaliser).
    c.executemany('INSERT INTO hadiths_fts(rowid, text_norm) VALUES(?,?)',
                  [(r[0], normalize(r[1])) for r in c.execute('SELECT id, text FROM hadiths').fetchall()])
    c.execute("INSERT INTO meta VALUES('source','fawazahmed0/hadith-api (The Unlicense) via jsDelivr, snapshot 2026-12-08')")
    c.execute("INSERT INTO meta VALUES('muslim_numbering','ref_no = Abd al-Baqi / sunnah.com reference (display first); seq_no = internal sequential')")
    db.commit()
    db.execute('VACUUM')
    db.close()
    size = os.path.getsize(OUT)
    print(json.dumps({'db': OUT, 'size_bytes': size,
                      'size_mb': round(size / 1048576, 2), 'report': report}, ensure_ascii=False, indent=1))

if __name__ == '__main__':
    main()
