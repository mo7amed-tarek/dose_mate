import 'package:flutter/material.dart';

class AppAnimations {
  AppAnimations._();

  static const Duration fast   = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 350);
  static const Duration slow   = Duration(milliseconds: 500);
  static const Duration page   = Duration(milliseconds: 300);

  static const Cubic smoothOut = Cubic(0.0, 0.0, 0.2, 1.0);

  // ── Spring curves for bouncy / "ra2eqa" feel ──
  static const Cubic springGentle = Cubic(0.34, 1.56, 0.64, 1.0);
  static const Cubic springSoft   = Cubic(0.25, 1.0, 0.5, 1.0);
  static const Cubic springBounce = Cubic(0.18, 1.25, 0.4, 1.0);

  // ── Easing curves ──
  static const Cubic easeOutBack  = Cubic(0.34, 0.0, 0.64, 1.0);
  static const Cubic easeInOutSoft = Cubic(0.65, 0.0, 0.35, 1.0);

  static const Offset defaultOffset = Offset(0, 0.06);
}

// ═══════════════════════════════════════════════════════════════
//  Fade + Slide (existing, kept for compatibility)
// ═══════════════════════════════════════════════════════════════
class FadeSlideTransition extends StatefulWidget {
  final bool show;
  final Widget child;
  final Duration duration;
  final Curve curve;
  final Offset offsetBegin;

  const FadeSlideTransition({
    super.key,
    required this.show,
    required this.child,
    this.duration = const Duration(milliseconds: 400),
    this.curve = AppAnimations.springSoft,
    this.offsetBegin = const Offset(0, 0.06),
  });

  @override
  State<FadeSlideTransition> createState() => _FadeSlideTransitionState();
}

class _FadeSlideTransitionState extends State<FadeSlideTransition>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slide;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(parent: _controller, curve: widget.curve);
    _slide = Tween<Offset>(begin: widget.offsetBegin, end: Offset.zero).animate(curved);
    _opacity = Tween<double>(begin: 0, end: 1).animate(curved);
    if (widget.show) _controller.forward();
  }

  @override
  void didUpdateWidget(FadeSlideTransition old) {
    super.didUpdateWidget(old);
    if (widget.show && !old.show) _controller.forward();
    if (!widget.show && old.show) _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (_, child) => Opacity(
        opacity: _opacity.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: _slide.value, child: child),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  Scale + Fade (premium entry)
// ═══════════════════════════════════════════════════════════════
class ScaleInTransition extends StatefulWidget {
  final bool show;
  final Widget child;
  final Duration duration;
  final Curve curve;
  final double beginScale;

  const ScaleInTransition({
    super.key,
    required this.show,
    required this.child,
    this.duration = const Duration(milliseconds: 400),
    this.curve = AppAnimations.springBounce,
    this.beginScale = 0.85,
  });

  @override
  State<ScaleInTransition> createState() => _ScaleInTransitionState();
}

class _ScaleInTransitionState extends State<ScaleInTransition>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final springCurve = CurvedAnimation(parent: _controller, curve: widget.curve);
    _scale = Tween<double>(begin: widget.beginScale, end: 1).animate(springCurve);
    // Use a separate non-overshooting curve for opacity
    final fadeCurve = CurvedAnimation(
      parent: _controller,
      curve: const Cubic(0.0, 0.0, 0.2, 1.0),
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(fadeCurve);
    if (widget.show) _controller.forward();
  }

  @override
  void didUpdateWidget(ScaleInTransition old) {
    super.didUpdateWidget(old);
    if (widget.show && !old.show) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (_, child) => Opacity(
        opacity: _opacity.value.clamp(0.0, 1.0),
        child: Transform.scale(scale: _scale.value, child: child),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  Pulse – infinite gentle pulse (icons, CTAs)
// ═══════════════════════════════════════════════════════════════
class PulseAnimation extends StatefulWidget {
  final Widget child;
  final double minScale;
  final double maxScale;
  final Duration duration;
  final Curve curve;
  final bool repeat;

  const PulseAnimation({
    super.key,
    required this.child,
    this.minScale = 0.92,
    this.maxScale = 1.08,
    this.duration = const Duration(milliseconds: 1200),
    this.curve = Curves.easeInOutSine,
    this.repeat = true,
  });

  @override
  State<PulseAnimation> createState() => _PulseAnimationState();
}

class _PulseAnimationState extends State<PulseAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = Tween<double>(begin: widget.minScale, end: widget.maxScale).animate(
      CurvedAnimation(parent: _controller, curve: widget.curve),
    );
    if (widget.repeat) {
      _controller.repeat(reverse: true);
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      child: widget.child,
      builder: (_, child) => Transform.scale(scale: _animation.value, child: child),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  Animated Counter
// ═══════════════════════════════════════════════════════════════
class AnimatedCounter extends StatefulWidget {
  final int target;
  final Duration duration;
  final TextStyle? style;

  const AnimatedCounter({
    super.key,
    required this.target,
    this.duration = const Duration(milliseconds: 800),
    this.style,
  });

  @override
  State<AnimatedCounter> createState() => _AnimatedCounterState();
}

class _AnimatedCounterState extends State<AnimatedCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  int _display = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(parent: _controller, curve: AppAnimations.springSoft);
    _animation = Tween<double>(begin: 0, end: widget.target.toDouble()).animate(curved);
    _animation.addListener(() => setState(() => _display = _animation.value.round()));
    _controller.forward();
  }

  @override
  void didUpdateWidget(AnimatedCounter old) {
    super.didUpdateWidget(old);
    if (old.target != widget.target) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text('$_display', style: widget.style);
  }
}

// ═══════════════════════════════════════════════════════════════
//  Page Route with spring
// ═══════════════════════════════════════════════════════════════
class SmoothPageRoute<T> extends PageRouteBuilder<T> {
  SmoothPageRoute({required Widget page, bool slideFromRight = false})
      : super(
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (_, animation, __, child) {
            final begin = slideFromRight
                ? const Offset(0.1, 0)
                : const Offset(-0.06, 0);
            final tween = Tween<Offset>(begin: begin, end: Offset.zero);
            final curved = animation.drive(
              CurveTween(curve: AppAnimations.springSoft),
            );
            return SlideTransition(
              position: curved.drive(tween),
              child: FadeTransition(opacity: curved, child: child),
            );
          },
          transitionDuration: AppAnimations.page,
        );
}

// ═══════════════════════════════════════════════════════════════
//  Staggered list with spring
// ═══════════════════════════════════════════════════════════════
class StaggeredListAnimation extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final Duration delayPerItem;

  const StaggeredListAnimation({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.delayPerItem = const Duration(milliseconds: 60),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(itemCount, (index) {
        return _StaggeredItem(
          index: index,
          delay: delayPerItem,
          child: itemBuilder(context, index),
        );
      }),
    );
  }
}

class _StaggeredItem extends StatefulWidget {
  final int index;
  final Duration delay;
  final Widget child;

  const _StaggeredItem({
    required this.index,
    required this.delay,
    required this.child,
  });

  @override
  State<_StaggeredItem> createState() => _StaggeredItemState();
}

class _StaggeredItemState extends State<_StaggeredItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: AppAnimations.springSoft,
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(curved);
    _slide = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(curved);
    Future.delayed(widget.delay * widget.index, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (_, child) => Opacity(
        opacity: _opacity.value,
        child: Transform.translate(offset: _slide.value, child: child),
      ),
    );
  }
}


