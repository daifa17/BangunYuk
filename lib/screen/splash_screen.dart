import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Layar pembuka aplikasi BangunYuk dengan animasi kontinu 60fps.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.nextScreen,
  });

  final Widget nextScreen;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Color _bgColor = Color(0xFFFEFEFE);
  static const Color _brandBrown = Color(0xFF3B2114);
  static const Color _brandOrange = Color(0xFFFF9500);

  // Kurva Expo-out: cepat di awal, melambat sangat halus di akhir.
  static const Curve _expoOut = Cubic(0.16, 1.0, 0.3, 1.0);

  static const AssetImage _logoAsset =
      AssetImage('assets/images/logo_bangunyuk.png');

  late final AnimationController _controller;
  late final Animation<double> _mascotOpacity;
  late final Animation<double> _mascotScale;
  late final Animation<double> _mascotDy;
  late final Animation<double> _wordmarkOpacity;
  late final Animation<double> _wordmarkDy;
  late final Animation<double> _wordmarkScale;

  bool _started = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );

    _mascotOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.32, curve: Curves.easeOut),
    );
    _mascotScale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.58, curve: Curves.easeOutBack),
      ),
    );
    _mascotDy = Tween<double>(begin: 18.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.58, curve: _expoOut),
      ),
    );

    _wordmarkOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.30, 0.70, curve: Curves.easeOut),
    );
    _wordmarkDy = Tween<double>(begin: 14.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.30, 0.88, curve: _expoOut),
      ),
    );
    _wordmarkScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.30, 0.88, curve: _expoOut),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _startAfterPrecache();
    }
  }

  Future<void> _startAfterPrecache() async {
    try {
      await precacheImage(_logoAsset, context);
    } catch (_) {}
    if (!mounted) return;

    await _controller.forward();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted || _navigated) return;
    _navigated = true;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, __, ___) => widget.nextScreen,
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOutCubic,
            ),
            child: child,
          );
        },
      ),
    );
  }

  double _dampedTiltRad(double t) {
    const start = 0.14;
    const end = 0.72;
    if (t <= start || t >= end) return 0.0;
    final local = (t - start) / (end - start);
    final envelope = math.sin(local * math.pi) * math.exp(-local * 2.2);
    final angleDeg = 3.8 * math.sin(local * math.pi * 4.0) * envelope;
    return angleDeg * math.pi / 180.0;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final logoSize = math.min(screenWidth * 0.44, 176.0);

    final mascotWidget = RepaintBoundary(
      child: Image(
        image: _logoAsset,
        width: logoSize,
        height: logoSize,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );

    final wordmarkWidget = RepaintBoundary(
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'Bangun',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 38,
                fontWeight: FontWeight.w800,
                height: 1.08,
                letterSpacing: -0.9,
                color: _brandBrown,
                shadows: const [
                  Shadow(color: _brandBrown, offset: Offset(0.4, 0)),
                ],
              ),
            ),
            TextSpan(
              text: 'Yuk',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 38,
                fontWeight: FontWeight.w800,
                height: 1.08,
                letterSpacing: -0.9,
                color: _brandOrange,
                shadows: const [
                  Shadow(color: _brandOrange, offset: Offset(0.4, 0)),
                ],
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final tilt = _dampedTiltRad(_controller.value);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.translate(
                    offset: Offset(0, _mascotDy.value),
                    child: Opacity(
                      opacity: _mascotOpacity.value.clamp(0.0, 1.0),
                      child: Transform.rotate(
                        angle: tilt,
                        child: Transform.scale(
                          scale: _mascotScale.value,
                          child: mascotWidget,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Transform.translate(
                    offset: Offset(0, _wordmarkDy.value),
                    child: Opacity(
                      opacity: _wordmarkOpacity.value.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: _wordmarkScale.value,
                        child: wordmarkWidget,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
