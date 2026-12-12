import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/vuza_theme.dart';

class VuzaOrb extends StatefulWidget {
  final double size;
  final bool isAnimating;

  const VuzaOrb({
    super.key,
    this.size = 180,
    this.isAnimating = true,
  });

  @override
  State<VuzaOrb> createState() => _VuzaOrbState();
}

class _VuzaOrbState extends State<VuzaOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    if (widget.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant VuzaOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isAnimating && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isAnimating && _controller.isAnimating) {
      _controller.stop();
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
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value * 2 * math.pi;
        final scale = widget.isAnimating ? 1.0 + 0.03 * math.sin(t) : 1.0;
        return Transform.scale(
          scale: scale,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Outer soft lavender aura
                Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: VuzaTheme.orbPeriwinkle.withOpacity(0.38),
                        blurRadius: widget.size * 0.32,
                        spreadRadius: widget.size * 0.05,
                      ),
                    ],
                  ),
                ),
                // Main 3D Glass Orb
                Container(
                  width: widget.size * 0.88,
                  height: widget.size * 0.88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.28, -0.32),
                      radius: 0.95,
                      colors: [
                        Colors.white.withOpacity(0.95),
                        const Color(0xFFB7BAFF),
                        VuzaTheme.orbPeriwinkle,
                        VuzaTheme.orbDeepViolet.withOpacity(0.88),
                      ],
                      stops: const [0.0, 0.35, 0.72, 1.0],
                    ),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.65),
                      width: 1.5,
                    ),
                  ),
                  child: ClipOval(
                    child: CustomPaint(
                      painter: _OrbRibbonPainter(phase: t),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OrbRibbonPainter extends CustomPainter {
  final double phase;
  _OrbRibbonPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()
      ..color = Colors.white.withOpacity(0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final paint2 = Paint()
      ..color = const Color(0xFF9DF0FF).withOpacity(0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final path1 = Path();
    final path2 = Path();

    for (double x = 0; x <= size.width; x += 2) {
      final norm = x / size.width;
      final y1 = size.height * 0.5 +
          math.sin(norm * math.pi * 2.2 + phase) * (size.height * 0.14);
      final y2 = size.height * 0.52 +
          math.cos(norm * math.pi * 2.0 - phase * 0.8) * (size.height * 0.16);
      if (x == 0) {
        path1.moveTo(x, y1);
        path2.moveTo(x, y2);
      } else {
        path1.lineTo(x, y1);
        path2.lineTo(x, y2);
      }
    }

    canvas.drawPath(path1, paint1);
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(covariant _OrbRibbonPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
