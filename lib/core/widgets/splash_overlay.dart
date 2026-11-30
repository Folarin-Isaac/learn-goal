import 'package:flutter/material.dart';
import 'package:lengoal/core/motion/app_motion.dart';
import 'package:lengoal/core/theme/app_colors.dart';

class SplashOverlay extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  static const double logoSize = 240 * 40 / 108;

  static const Duration duration = Duration(milliseconds: 1500);

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SplashOverlay.duration,
  );

  bool _started = false;
  bool _done = false;
  bool _reduced = false;

  late final Animation<double> _markScale = _sequence([
    (0.03, 1, null),
    (0.07, 0.965, Curves.easeOut),
    (0.14, 1, Curves.easeOutCubic),
    (0.76, 1, null),
  ]);

  late final Animation<double> _dotLift = _sequence([
    (0.11, 0, null),
    (0.21, -0.4, Curves.easeOutCubic),
    (0.16, 0, Curves.easeInCubic),
    (0.52, 0, null),
  ]);

  late final Animation<double> _dotSquash = _sequence([
    (0.03, 1, null),
    (0.08, 0.9, Curves.easeOut),
    (0.05, 1.08, Curves.easeOutCubic),
    (0.14, 1, Curves.easeInOut),
    (0.18, 1, null),
    (0.04, 0.74, Curves.easeOut),
    (0.14, 1, Curves.elasticOut),
    (0.34, 1, null),
  ]);

  late final Animation<double> _halo = _sequence([
    (0.06, 0, null),
    (0.30, 1, Curves.easeOutCubic),
    (0.24, 0.75, Curves.easeInOut),
    (0.18, 0, Curves.easeIn),
    (0.22, 0, null),
  ]);

  late final Animation<double> _ripple = _interval(0.48, 0.84);

  late final Animation<double> _logoOpacity = Tween<double>(
    begin: 1,
    end: 0,
  ).animate(_interval(0.66, 0.86, AppMotion.exit));

  late final Animation<double> _logoScale = Tween<double>(
    begin: 1,
    end: 0.94,
  ).animate(_interval(0.64, 0.88, AppMotion.standard));

  late final Animation<double> _backgroundOpacity = Tween<double>(
    begin: 1,
    end: 0,
  ).animate(_interval(0.74, 1, AppMotion.standard));

  Animation<double> _interval(
    double begin,
    double end, [
    Curve curve = Curves.linear,
  ]) {
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(begin, end, curve: curve),
    );
  }

  Animation<double> _sequence(List<(double, double, Curve?)> steps) {
    var from = steps.first.$2;
    final items = <TweenSequenceItem<double>>[];
    for (final (weight, to, curve) in steps) {
      final tween = curve == null
          ? ConstantTween<double>(to)
          : Tween<double>(begin: from, end: to).chain(CurveTween(curve: curve));
      items.add(TweenSequenceItem(tween: tween, weight: weight));
      from = to;
    }
    return TweenSequence<double>(items).animate(_controller);
  }

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _done = true);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduced = AppMotion.reduced(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_reduced) {
        _controller.duration = AppMotion.slow;
      }
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _SplashFrame get _frame {
    if (_reduced) {
      return _SplashFrame(opacity: 1 - _controller.value);
    }
    return _SplashFrame(
      markScale: _markScale.value,
      dotLift: _dotLift.value,
      dotSquash: _dotSquash.value,
      halo: _halo.value,
      ripple: _ripple.value,
      logoOpacity: _logoOpacity.value,
      logoScale: _logoScale.value,
      backgroundOpacity: _backgroundOpacity.value,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        widget.child,
        if (!_done)
          Positioned.fill(
            child: AbsorbPointer(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) => CustomPaint(
                      size: Size.infinite,
                      painter: _SplashPainter(_frame),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SplashFrame {
  const new({
    this.markScale = 1,
    this.dotLift = 0,
    this.dotSquash = 1,
    this.halo = 0,
    this.ripple = 0,
    this.logoOpacity = 1,
    this.logoScale = 1,
    this.backgroundOpacity = 1,
    this.opacity = 1,
  });

  final double markScale;
  final double dotLift;
  final double dotSquash;
  final double halo;
  final double ripple;
  final double logoOpacity;
  final double logoScale;
  final double backgroundOpacity;
  final double opacity;
}

class _SplashPainter extends CustomPainter {
  const new(this.frame);

  final _SplashFrame frame;

  static const double _unit = 76;
  static const List<Offset> _bar = [
    Offset(25.332, 0),
    Offset(25.332, 76),
    Offset(0, 76),
    Offset(0, 25.3325),
  ];
  static const List<Offset> _base = [
    Offset(76, 50.6646),
    Offset(76, 76),
    Offset(50.668, 76),
    Offset(25.332, 50.6646),
  ];
  static const Offset _dotCenter = Offset(63.3319, 25.3324);
  static const double _dotRadius = 12.664;

  @override
  void paint(Canvas canvas, Size size) {
    final f = frame;
    if (f.opacity <= 0) return;
    final fade = f.opacity < 1;
    if (fade) {
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = Colors.white.withValues(alpha: f.opacity),
      );
    }

    const logo = SplashOverlay.logoSize;
    const k = logo / _unit;
    final screenCenter = size.center(Offset.zero);
    final origin = screenCenter - const Offset(logo / 2, logo / 2);

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = AppColors.brandPrimary.withValues(alpha: f.backgroundOpacity),
    );

    final halo = f.halo * f.backgroundOpacity;
    if (halo > 0) {
      const haloRadius = logo * 1.6;
      canvas.drawCircle(
        screenCenter,
        haloRadius,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.16 * halo),
                  Colors.white.withValues(alpha: 0),
                ],
              ).createShader(
                Rect.fromCircle(center: screenCenter, radius: haloRadius),
              ),
      );
    }

    if (f.logoOpacity > 0) {
      final logoFade = f.logoOpacity < 1;
      if (logoFade) {
        canvas.saveLayer(
          Offset.zero & size,
          Paint()..color = Colors.white.withValues(alpha: f.logoOpacity),
        );
      }
      canvas
        ..save()
        ..translate(screenCenter.dx, screenCenter.dy)
        ..scale(f.markScale * f.logoScale)
        ..translate(-screenCenter.dx, -screenCenter.dy);

      final white = Paint()..color = Colors.white;
      canvas
        ..drawPath(_polygon(_bar, k, origin), white)
        ..drawPath(_polygon(_base, k, origin), white);

      const dotRadius = _dotRadius * k;
      final restingDot = origin + _dotCenter * k;

      if (f.ripple > 0 && f.ripple < 1) {
        final p = Curves.easeOutCubic.transform(f.ripple);
        canvas.drawCircle(
          restingDot,
          dotRadius * (1 + 2.4 * p),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (3 * (1 - p) + 0.5) * k
            ..color = AppColors.brandGreen.withValues(
              alpha: 0.6 * (1 - f.ripple),
            ),
        );
      }

      final squashY = f.dotSquash;
      final squashX = 2 - f.dotSquash;
      final center =
          restingDot + Offset(0, f.dotLift * logo + dotRadius * (1 - squashY));
      canvas
        ..drawOval(
          Rect.fromCenter(
            center: center,
            width: dotRadius * 2 * squashX,
            height: dotRadius * 2 * squashY,
          ),
          Paint()..color = AppColors.brandGreen,
        )
        ..restore();
      if (logoFade) canvas.restore();
    }

    if (fade) canvas.restore();
  }

  Path _polygon(List<Offset> points, double k, Offset origin) {
    return Path()..addPolygon([for (final p in points) origin + p * k], true);
  }

  @override
  bool shouldRepaint(_SplashPainter oldDelegate) => true;
}
