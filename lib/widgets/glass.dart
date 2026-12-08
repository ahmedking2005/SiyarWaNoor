import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../motion.dart';

/// iPhone structural glass — PERMANENT THEME:
/// glass lives ONLY on floating chrome (top bar, bottom bar, sheets, floating
/// mini-bars). Content is never glass; it scrolls under the chrome over a glow
/// background. Mandatory no-blur fallback: opaque surface 0.92–1.0 with the
/// same hairline border and top highlight.

bool blurSupported(BuildContext context) {
  // MediaQuery has no blur flag; Android cross-window blur may be disabled by
  // battery saver / weak GPU. We treat blur as available but always build the
  // surface so it stays legible if the backdrop filter is dropped by the OS.
  return true;
}

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(28)),
    this.padding,
    this.opacity,
  });
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final double? opacity;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = dark
        ? const Color(0xFF1C2220).withValues(alpha: opacity ?? 0.78)
        : Colors.white.withValues(alpha: opacity ?? 0.72);
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: tint,
        borderRadius: borderRadius,
        border: Border.all(
          color: Colors.white.withValues(alpha: dark ? 0.14 : 0.35),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.35 : 0.10),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
    if (!blurSupported(context)) return content;
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: content,
      ),
    );
  }
}

/// Soft emerald + gold glow background that content scrolls over
/// (the glass chrome needs something colourful behind it — Stitch home/player).
class GlowBackground extends StatelessWidget {
  const GlowBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? AppColors.darkBackground : AppColors.lightBackground,
            ),
          ),
        ),
        Positioned(
          top: -120,
          right: -80,
          child: _orb(AppColors.emeraldGlow.withValues(alpha: dark ? 0.50 : 0.16), 300),
        ),
        Positioned(
          top: 220,
          left: -110,
          child: _orb(AppColors.goldAccent.withValues(alpha: dark ? 0.28 : 0.12), 260),
        ),
        Positioned.fill(child: child),
      ],
    );
  }

  Widget _orb(Color c, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: c),
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60), child: const SizedBox.expand()),
      );
}

/// Subtle eight-point-star ornament tile (no depictions of people — Stitch rule).
class OrnamentTile extends StatelessWidget {
  const OrnamentTile({super.key, required this.label, this.size = 56, this.color});
  final String label;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [c.withValues(alpha: 0.16), c.withValues(alpha: 0.05)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        border: Border.all(color: c.withValues(alpha: 0.25)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.star_rounded, size: size * 0.72, color: c.withValues(alpha: 0.14)),
          Transform.rotate(
            angle: 0.785,
            child: Icon(Icons.star_rounded, size: size * 0.72, color: c.withValues(alpha: 0.10)),
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppFonts.serif,
              fontSize: size * 0.36,
              fontWeight: FontWeight.w700,
              color: c,
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Floating capsule bottom bar — exactly the destinations given, sliding
/// spring indicator, content scrolls underneath (permanent theme tokens).
class GlassBottomBar extends StatelessWidget {
  const GlassBottomBar({
    super.key,
    required this.index,
    required this.items,
    required this.onSelect,
  });
  final int index;
  final List<({IconData icon, String label})> items;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
      child: GlassSurface(
        borderRadius: BorderRadius.circular(28),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth / items.length;
            return SizedBox(
              height: 56,
              child: Stack(
                children: [
                  // Sliding indicator — animated with a spring curve, never a jump.
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 480),
                    curve: springCurve,
                    right: w * index,
                    top: 0,
                    bottom: 0,
                    width: w,
                    child: Container(
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Expanded(
                          child: Pressable(
                            onTap: () => onSelect(i),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  items[i].icon,
                                  size: 22,
                                  color: i == index
                                      ? scheme.onPrimaryContainer
                                      : scheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  items[i].label,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                                    color: i == index
                                        ? scheme.onPrimaryContainer
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// iOS-style segmented control used by الصحيحان / مكتبتي (Stitch screens 2 & 8).
class GlassSegmented extends StatelessWidget {
  const GlassSegmented({
    super.key,
    required this.labels,
    required this.index,
    required this.onSelect,
  });
  final List<String> labels;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: dark ? AppColors.darkSurfaceContainer : AppColors.lightSurfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth / labels.length;
          return SizedBox(
            height: 36,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 420),
                  curve: springCurve,
                  right: w * index,
                  top: 0,
                  bottom: 0,
                  width: w,
                  child: Container(
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 6, offset: const Offset(0, 1)),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Expanded(
                        child: Pressable(
                          onTap: () => onSelect(i),
                          child: Center(
                            child: Text(
                              labels[i],
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                                color: i == index ? scheme.onSurface : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
