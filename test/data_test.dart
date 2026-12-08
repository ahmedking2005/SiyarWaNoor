import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_wa_noor/data/hadith_repository.dart';

void main() {
  test('normalizeArabic unifies forms and strips diacritics', () {
    expect(normalizeArabic('إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ'), 'انما الاعمال بالنيات');
    expect(normalizeArabic('موسىٰ و عيسى'), 'موسي و عيسي');
  });

  test('stripDiacritics keeps letters intact', () {
    expect(stripDiacritics('كَلِمَتَانِ حَبِيبَتَانِ'), 'كلمتان حبيبتان');
  });
}
