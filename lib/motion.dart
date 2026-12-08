import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Ahmed's standing motion spec (implemented, not decorative):
/// springs everywhere, press = scale 0.97 with spring-back, no ripple,
/// staggered entrances, bouncing overscroll (BouncingScrollPhysics at call sites).

/// A true spring curve backed by a physics SpringSimulation.
class SpringCurve extends Curve {
  const SpringCurve({this.stiffness = 170, this.damping = 22, this.mass = 1});
  final double stiffness;
  final double damping;
  final double mass;

  @override
  double transformInternal(double t) {
    final sim = SpringSimulation(
      SpringDescription(mass: mass, stiffness: stiffness, damping: damping),
      0,
      1,
      0,
    );
    return sim.x(t).clamp(0.0, 1.15);
  }
}

const springCurve = SpringCurve();
const sheetSpringCurve = SpringCurve(stiffness: 260, damping: 30); // damping ratio ~0.8 feel

/// Pressable surface: scales to 0.97 on press and springs back on release.
/// Replaces InkWell/ripple across the whole app.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.borderRadius,
  });
  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final BorderRadius? borderRadius;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController.unbounded(vsync: this, value: 1);

  void _down() {
    if (!widget.enabled) return;
    _c.animateTo(0.97, duration: const Duration(milliseconds: 90), curve: Curves.easeOut);
  }

  void _up() {
    _c.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 500, damping: 22),
        _c.value,
        1,
        0,
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _down(),
      onTapUp: (_) => _up(),
      onTapCancel: _up,
      onTap: widget.enabled ? widget.onTap : null,
      child: ScaleTransition(scale: _c, child: widget.child),
    );
  }
}

/// Staggered entrance: fades + rises each child with a per-index delay,
/// driven by a spring curve (used for cards/lists on every screen).
///
/// Plays EXACTLY ONCE per [onceKey] for the whole app session. List children
/// are disposed and re-created as they scroll in and out of the cache extent;
/// without the once-only registry every re-creation replayed the fade/rise,
/// and because Transform/Opacity are paint-only effects the mid-animation
/// cards were painted offset and translucent OVER their neighbours — the
/// overlap/ghosting Ahmed saw on Home, Stories and the Sahihs book list.
/// Once a key has played, the child is returned bare: no Opacity, no
/// Transform, clean separated cards at every scroll position.
class StaggerItem extends StatefulWidget {
  const StaggerItem({super.key, required this.index, required this.child, this.onceKey});
  final int index;
  final Widget child;

  /// Stable identity of the item (story id, book key, hadith key…). The
  /// entrance runs only the first time a key is seen; later builds — list
  /// recycling, parent rebuilds, tab revisits — render the child directly.
  final Object? onceKey;

  static final Set<Object> _playedKeys = <Object>{};

  @override
  State<StaggerItem> createState() => _StaggerItemState();
}

class _StaggerItemState extends State<StaggerItem> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _curved;
  late final bool _animate;

  @override
  void initState() {
    super.initState();
    final key = widget.onceKey;
    _animate = key == null || StaggerItem._playedKeys.add(key);
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 420 + widget.index.clamp(0, 8) * 70),
      value: _animate ? 0 : 1,
    );
    _curved = CurvedAnimation(parent: _c, curve: springCurve);
    if (_animate) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_animate) return widget.child;
    return AnimatedBuilder(
      animation: _curved,
      child: widget.child,
      builder: (context, child) {
        final v = _curved.value;
        if (v >= 1) return child!;
        return Opacity(
          opacity: v.clamp(0, 1),
          child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: child),
        );
      },
    );
  }
}

/// Page route with springy slide+fade instead of the default jump cut.
class SpringPageRoute<T> extends PageRouteBuilder<T> {
  SpringPageRoute({required WidgetBuilder builder, super.settings})
      : super(
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (c, a, s) => builder(c),
          transitionsBuilder: (context, animation, secondary, child) {
            final curved = CurvedAnimation(parent: animation, curve: springCurve);
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.06),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}

Future<T?> pushSpring<T>(BuildContext context, Widget page) {
  return Navigator.of(context).push<T>(SpringPageRoute(builder: (_) => page));
}
