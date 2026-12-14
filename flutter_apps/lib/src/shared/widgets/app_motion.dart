import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_apps/src/core/app_colors.dart';

/// All motion lives here. Everything honours the system "reduce motion" setting.
bool _still(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Slides and fades its child in. Widgets that appear in the same frame are
/// staggered automatically, one after another.
class Reveal extends StatefulWidget {
  const Reveal({
    required this.child,
    this.from = const Offset(0, 28),
    super.key,
  });

  final Widget child;
  final Offset from;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  static int _queued = 0;

  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    if (_queued == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _queued = 0);
    }
    final delay = math.min(_queued++, 8) * 60;
    final total = delay + 480;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    )..forward();
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_still(context)) return widget.child;
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _progress.value,
        child: Transform.translate(
          offset: widget.from * (1 - _progress.value),
          child: child,
        ),
      ),
    );
  }
}

/// Springs in from small to full size (icons, badges).
class PopIn extends StatelessWidget {
  const PopIn({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (_still(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.elasticOut,
      child: child,
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
    );
  }
}

/// Shrinks a little while pressed. It only watches the pointer, so the
/// child's own tap handling is untouched.
class Pressable extends StatefulWidget {
  const Pressable({required this.child, super.key});

  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (mounted && _down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !_still(context) ? .94 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Status icon for success / submitted sheets: pops in, then sends out rings.
class AppPulseIcon extends StatefulWidget {
  const AppPulseIcon({
    required this.icon,
    this.color = AppColors.primarySoft,
    this.iconColor = AppColors.primary,
    this.size = 48,
    super.key,
  });

  final IconData icon;
  final Color color;
  final Color iconColor;
  final double size;

  @override
  State<AppPulseIcon> createState() => _AppPulseIconState();
}

class _AppPulseIconState extends State<AppPulseIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      child: Icon(
        widget.icon,
        color: widget.iconColor,
        size: widget.size * .56,
      ),
    );
    if (_still(context)) return badge;
    return AnimatedBuilder(
      animation: _controller,
      child: PopIn(child: badge),
      builder: (context, child) => CustomPaint(
        painter: _RingPainter(_controller.value, widget.iconColor),
        child: child,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width / 2 + t * 10,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: (1 - t) * .5),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t || old.color != color;
}

/// Loading indicator: three bars rising in turn.
class AppLoader extends StatefulWidget {
  const AppLoader({this.color = AppColors.primary, this.size = 32, super.key});

  final Color color;
  final double size;

  @override
  State<AppLoader> createState() => _AppLoaderState();
}

class _AppLoaderState extends State<AppLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: widget.size * .18,
                  height:
                      widget.size *
                      (.3 +
                          .6 *
                              math
                                  .sin(
                                    (_controller.value - i * .15) * math.pi * 2,
                                  )
                                  .abs()),
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(widget.size),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Route transition used by every pushed page: slide, fade and a slight zoom.
class AppPageTransitions extends PageTransitionsBuilder {
  const AppPageTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_still(context)) return child;
    final enter = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    final leave = secondaryAnimation.drive(
      CurveTween(curve: Curves.easeInOutCubic),
    );
    return SlideTransition(
      position: leave.drive(
        Tween(begin: Offset.zero, end: const Offset(-.2, 0)),
      ),
      child: SlideTransition(
        position: enter.drive(
          Tween(begin: const Offset(.3, 0), end: Offset.zero),
        ),
        child: ScaleTransition(
          scale: enter.drive(Tween(begin: .96, end: 1)),
          child: FadeTransition(opacity: enter, child: child),
        ),
      ),
    );
  }
}
