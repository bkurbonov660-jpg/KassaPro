import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'ui_common.dart';

class PulseSplashOverlay extends StatefulWidget {
  final Widget child;
  const PulseSplashOverlay({required this.child, super.key});

  @override
  State<PulseSplashOverlay> createState() => _PulseSplashOverlayState();
}

class _PulseSplashOverlayState extends State<PulseSplashOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _ctl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed && mounted) {
          setState(() => _done = true);
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        AnimatedBuilder(
          animation: _ctl,
          builder: (context, _) {
            final t = _ctl.value;
            // Плавное исчезновение заставки в конце (0.86 -> 1.0)
            final overlayOpacity = t < 0.86 ? 1.0 : (1.0 - ((t - 0.86) / 0.14)).clamp(0.0, 1.0);
            // Проявление заголовка «ДОРАМА» и «Pulse» (0.0 -> 0.22)
            final titleFade = (t / 0.22).clamp(0.0, 1.0);
            // Бег линии пульса сердца (0.14 -> 0.74)
            final pulseT = ((t - 0.14) / 0.60).clamp(0.0, 1.0);
            // Момент прохождения пульса прямо через букву 'e' (вокруг pulseT ≈ 0.62)
            final hitDist = (pulseT - 0.62).abs();
            final eGlow = (1.0 - (hitDist / 0.18)).clamp(0.0, 1.0);
            final eScale = 1.0 + 0.16 * math.sin(eGlow * math.pi);
            // Финальная фиксация логотипа (0.70 -> 0.88)
            final lockupT = ((t - 0.68) / 0.18).clamp(0.0, 1.0);

            return IgnorePointer(
              ignoring: overlayOpacity < 0.1,
              child: Opacity(
                opacity: overlayOpacity,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0.0, -0.08),
                      radius: 0.95,
                      colors: [Color(0xFF1A1E28), C.bg],
                    ),
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 320,
                      height: 220,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Тёплое сияние за логотипом при проходе пульса
                          Container(
                            width: 170 + 40 * eGlow,
                            height: 170 + 40 * eGlow,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  C.pk.withOpacity(0.16 + 0.16 * eGlow),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                          // Слой 1: Надпись ДОРАМА и слово Puls + анимированная буква 'e'
                          Opacity(
                            opacity: titleFade,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'ДОРАМА',
                                  style: TextStyle(
                                    color: C.pk.withOpacity(0.88),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 6.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    const Text(
                                      'Puls',
                                      style: TextStyle(
                                        fontFamily: 'serif',
                                        fontSize: 54,
                                        fontWeight: FontWeight.w900,
                                        color: C.tx,
                                        letterSpacing: 1.5,
                                        height: 1.0,
                                      ),
                                    ),
                                    Transform.scale(
                                      scale: eScale,
                                      child: Text(
                                        'e',
                                        style: TextStyle(
                                          fontFamily: 'serif',
                                          fontSize: 54,
                                          fontWeight: FontWeight.w900,
                                          color: Color.lerp(C.tx, C.pk, (eGlow * 0.9 + lockupT * 0.85).clamp(0.0, 1.0)),
                                          letterSpacing: 1.5,
                                          height: 1.0,
                                          shadows: [
                                            Shadow(
                                              color: C.pk.withOpacity(0.55 * (eGlow + lockupT * 0.5).clamp(0.0, 1.0)),
                                              blurRadius: 18,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Opacity(
                                  opacity: lockupT,
                                  child: Text(
                                    'КОРЕЙСКИЕ ДОРАМЫ · 2026',
                                    style: TextStyle(
                                      color: C.tx2.withOpacity(0.85),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 2.8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Слой 2: Линия пульса сердца, пробегающая прямо ЧЕРЕЗ букву 'e' + бегущее сердечко
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _PulseThroughEPainter(
                                progress: pulseT,
                                lockup: lockupT,
                                eGlow: eGlow,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _PulseThroughEPainter extends CustomPainter {
  final double progress;
  final double lockup;
  final double eGlow;
  const _PulseThroughEPainter({
    required this.progress,
    required this.lockup,
    required this.eGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.001) return;
    final w = size.width;
    final cy = size.height * 0.51; // ровно по центру высоты буквы 'e'

    // Построение ЭКГ-траектории: ровный вход слева -> резкий удар пульса прямо через букву 'e' (x ≈ 0.67w) -> выход вправо
    final path = Path()
      ..moveTo(w * 0.06, cy)
      ..lineTo(w * 0.52, cy)
      ..lineTo(w * 0.57, cy - 8)
      ..lineTo(w * 0.61, cy + 12)
      ..lineTo(w * 0.665, cy - 42) // пик пульса прямо через букву 'e'
      ..lineTo(w * 0.715, cy + 28)
      ..lineTo(w * 0.76, cy - 10)
      ..lineTo(w * 0.80, cy)
      ..lineTo(w * 0.94, cy);

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final drawLen = metric.length * progress;
    final sub = metric.extractPath(0, drawLen);

    // Мягкое свечение линии пульса
    final glowPaint = Paint()
      ..color = C.pk.withOpacity(0.32 + 0.25 * eGlow)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawPath(sub, glowPaint);

    // Чёткая золотая линия пульса (как на логотипе)
    final linePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x00E2B45A), C.pk, Color(0xFFFFD88A), C.pk],
        stops: [0.0, 0.25, 0.68, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(sub, linePaint);

    // Бегущее маленькое сердце / искра на острие пульса
    final tangent = metric.getTangentForOffset(drawLen);
    if (tangent != null) {
      final pos = tangent.position;
      if (progress < 0.98) {
        _drawMiniHeart(canvas, pos, 6.2 + 2.2 * eGlow, C.pk);
      } else {
        // В финале маленькое сердце остаётся у правого края логотипа, как фирменный знак
        _drawMiniHeart(canvas, Offset(w * 0.94, cy), 5.5 + 1.2 * lockup, C.pk);
      }
    }
  }

  void _drawMiniHeart(Canvas canvas, Offset c, double r, Color color) {
    final p = Path();
    p.moveTo(c.dx, c.dy + r * 0.65);
    p.cubicTo(c.dx - r * 1.1, c.dy - r * 0.1, c.dx - r * 0.6, c.dy - r * 0.95, c.dx, c.dy - r * 0.35);
    p.cubicTo(c.dx + r * 0.6, c.dy - r * 0.95, c.dx + r * 1.1, c.dy - r * 0.1, c.dx, c.dy + r * 0.65);
    p.close();
    canvas.drawPath(
      p,
      Paint()
        ..color = color.withOpacity(0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(p, Paint()..color = const Color(0xFFFFE09E));
  }

  @override
  bool shouldRepaint(covariant _PulseThroughEPainter old) =>
      old.progress != progress || old.lockup != lockup || old.eGlow != eGlow;
}
