import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../widgets/glass.dart';

/// Stitch screen 9 — Settings (الإعدادات): grouped list, iOS switches ONLY
/// (no checkboxes — permanent theme), reading font slider, sources rows.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(icon: const Icon(Icons.arrow_forward), onPressed: () => Navigator.pop(context)),
                    const Text('الإعدادات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                  children: [
                    _groupLabel(context, 'القراءة والمظهر'),
                    _group(context, [
                      _switchRow(
                        'إظهار التشكيل',
                        state.showDiacritics,
                        (v) => state.update(() => state.showDiacritics = v),
                      ),
                      _divider(context),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('الوضع الليلي', style: TextStyle(fontSize: 15.5)),
                            const SizedBox(height: 8),
                            GlassSegmented(
                              labels: const ['تلقائي', 'فاتح', 'داكن'],
                              index: switch (state.themeMode) {
                                ThemeMode.system => 0,
                                ThemeMode.light => 1,
                                ThemeMode.dark => 2,
                              },
                              onSelect: (i) => state.update(() {
                                state.themeMode = switch (i) {
                                  1 => ThemeMode.light,
                                  2 => ThemeMode.dark,
                                  _ => ThemeMode.system,
                                };
                              }),
                            ),
                          ],
                        ),
                      ),
                      _divider(context),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('حجم خط القراءة', style: TextStyle(fontSize: 15.5)),
                                Text('${(state.fontScale * 100).round()}٪',
                                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
                              ],
                            ),
                            CupertinoSlider(
                              value: state.fontScale,
                              min: 0.85,
                              max: 1.35,
                              onChanged: (v) => state.update(() => state.fontScale = v),
                            ),
                          ],
                        ),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    _groupLabel(context, 'الصوت والتنزيل'),
                    _group(context, [
                      _switchRow(
                        'التنزيل عبر Wi-Fi فقط',
                        state.wifiOnlyDownloads,
                        (v) => state.update(() => state.wifiOnlyDownloads = v),
                      ),
                      _divider(context),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            const Expanded(child: Text('جودة الصوت', style: TextStyle(fontSize: 15.5))),
                            SizedBox(
                              width: 170,
                              child: GlassSegmented(
                                labels: const ['متوسطة', 'عالية'],
                                index: state.highAudioQuality ? 1 : 0,
                                onSelect: (i) => state.update(() => state.highAudioQuality = i == 1),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    _groupLabel(context, 'التوثيق والمعلومات'),
                    _group(context, [
                      ListTile(
                        title: const Text('المصادر والمنهجية'),
                        trailing: const Icon(Icons.chevron_right, size: 18),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SourcesScreen()),
                        ),
                      ),
                      _divider(context),
                      const ListTile(
                        title: Text('عن التطبيق'),
                        subtitle: Text('سِيَر ونور — الإصدار 1.0.0\nصحيح البخاري وصحيح مسلم ومكتبة قصص بصوت التطبيق الخاص.'),
                      ),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _groupLabel(BuildContext context, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6, right: 4),
        child: Text(t,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );

  Widget _group(BuildContext context, List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Column(children: children),
      );

  Widget _divider(BuildContext context) =>
      Divider(height: 1, indent: 16, color: Theme.of(context).colorScheme.outlineVariant);

  Widget _switchRow(String label, bool value, ValueChanged<bool> onChanged) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15.5))),
            CupertinoSwitch(value: value, onChanged: onChanged),
          ],
        ),
      );
}

/// المصادر والمنهجية — mandatory trust screen (research.md §6.1).
class SourcesScreen extends StatelessWidget {
  const SourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المصادر والمنهجية')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: const [
          Text('منهجية هذا التطبيق', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          SizedBox(height: 10),
          Text(
            '• نصوص الأحاديث مأخوذة من قاعدة بيانات fawazahmed0/hadith-api المفتوحة (ترخيص Unlicense — ملك عام)، '
            'وهي مطابقة لطبعة محمد فؤاد عبد الباقي المعتمدة في sunnah.com.\n\n'
            '• ترقيم صحيح مسلم المعروض هو الترقيم المرجعي (عبد الباقي، حتى 3033)، ويحتفظ التطبيق داخليًا '
            'بالرقم التسلسلي الكامل للروايات (7563 رواية بالمكررات) دون خلط بين النظامين.\n\n'
            '• ورود الحديث في الصحيحين هو حكم صحته؛ لذلك لا يعرض التطبيق «درجات» مخترعة، بل شارة «صحيح».\n\n'
            '• نصوص القصص مكتوبة أصلًا لهذا التطبيق من القرآن الكريم وكتب التراث العامة (ابن كثير، ابن هشام)، '
            'ولا يُنقل أي نص حديث محمي بحقوق النشر.\n\n'
            '• التعليق الصوتي يُنتج بصوت عصبي خاص بالتطبيق ويُنشر كحزم صوتية — لا يستخدم التطبيق صوت نظام التشغيل الآلي إطلاقًا.\n\n'
            '• عدد محدود من الروايات (خصوصًا في مقدمة صحيح مسلم) نصّها غير متوفر في مصدر البيانات الحالي؛ '
            'يعرض التطبيق مواضعها وأرقامها مع تنبيه صريح بدل إخفائها.',
            style: TextStyle(fontSize: 15.5, height: 1.9),
          ),
        ],
      ),
    );
  }
}
