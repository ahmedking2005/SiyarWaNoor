import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../data/hadith_repository.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../motion.dart';

/// Hadith card as in Stitch screen 3: number badge, large serif text,
/// chips row (الكتاب • الرقم • صحيح), actions: favorite / copy / share.
class HadithCard extends StatelessWidget {
  const HadithCard({super.key, required this.hadith, required this.bookName});
  final Hadith hadith;
  final String bookName;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isFav = state.favHadith.contains(hadith.favKey);
    final text = state.showDiacritics ? hadith.text : stripDiacritics(hadith.text);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.25 : 0.04), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.goldAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'حديث رقم ${hadith.displayNo}',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.goldAccent),
                ),
              ),
              const Spacer(),
              _chip(context, bookName),
              const SizedBox(width: 6),
              _chip(context, 'صحيح'),
            ],
          ),
          const SizedBox(height: 12),
          if (hadith.textMissing)
            Text(
              'نص هذا الحديث غير متوفر في مصدر البيانات الحالي — الرقم والموضع محفوظان للتحقق.',
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            )
          else
            Text(
              text,
              style: TextStyle(
                fontFamily: AppFonts.serif,
                fontSize: 20 * state.fontScale,
                height: 1.9,
                color: scheme.onSurface,
              ),
            ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'المفضلة',
                onPressed: () => state.toggleFavHadith(hadith.favKey),
                icon: Icon(
                  isFav ? Icons.bookmark : Icons.bookmark_border,
                  color: isFav ? AppColors.goldAccent : scheme.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: 'نسخ',
                onPressed: () async {
                  // No SnackBar (permanent theme) — haptic confirms the copy.
                  await Clipboard.setData(ClipboardData(text: hadith.text));
                  HapticFeedback.lightImpact();
                },
                icon: Icon(Icons.copy_outlined, color: scheme.onSurfaceVariant),
              ),
              IconButton(
                tooltip: 'مشاركة',
                onPressed: () => SharePlus.instance.share(
                  ShareParams(text: '${hadith.text}\n\n— ${hadith.collectionNameAr}، حديث رقم ${hadith.displayNo}'),
                ),
                icon: Icon(Icons.share_outlined, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String label) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant)),
    );
  }
}

/// Small pressable card shell used across screens.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.onTap, this.padding});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.25 : 0.04), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Pressable(onTap: onTap, child: card);
  }
}
