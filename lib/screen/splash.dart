import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:wild_music/storage/theme.dart';

class SplashScreen extends StatefulWidget {
    const SplashScreen({
        super.key,
        required this.onFinished,
    });

    final VoidCallback onFinished;

    @override
    State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {

    late final AnimationController controller;

    @override
    void initState() {
        super.initState();

        controller = AnimationController(
            vsync: this,
            duration: const Duration(seconds: 5),
        );

        controller.forward().then((_) {
            if (mounted) {
                widget.onFinished();
            }
        });
    }

    @override
    void dispose() {
        controller.dispose();
        super.dispose();
    }

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            backgroundColor: primaryColor,
            body: AnimatedBuilder(
                animation: controller,
                builder: (context, child) {
                    final t = controller.value;

                    final opacity = math.min(
                        math.min(t / 0.2, (1 - t) / 0.2),
                        1.0,
                    ).clamp(0.0, 1.0);

                    return Opacity(
                        opacity: opacity,
                        child: Stack(
                            fit: StackFit.expand,
                            alignment: Alignment.center,
                            children: [
                                CustomPaint(
                                    painter: _VisualizerPainter(
                                        time: t * math.pi * 4,
                                        color: secondColor,
                                    ),
                                ),

                                Center(
                                    child: Text(
                                        'WILD MUSIC',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            color: secondColor,
                                            fontSize: 36,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 5,
                                            shadows: [
                                                Shadow(
                                                    color: primaryColor,
                                                    blurRadius: 20,
                                                ),
                                            ],
                                        ),
                                    ),
                                ),
                            ],
                        ),
                    );
                },
            ),
        );
    }
}

class _VisualizerPainter extends CustomPainter {
    _VisualizerPainter({
        required this.time,
        required this.color,
    });

    final double time;
    final Color color;

    @override
    void paint(Canvas canvas, Size size) {
        const int count = 45;
        const double spacing = 3.0;

        final double step = size.width / count;
        final double barWidth = math.max(1, step - spacing);
        final double centerY = size.height / 2;

        for (int i = 0; i < count; i++) {
            final double x = i * step;

            final double distance =
                (i - (count - 1) / 2).abs() / ((count - 1) / 2);

            final double envelope =
                math.pow(1 - distance, 1.5).toDouble();

            final double wave1 = math.sin(time * 1.4 + i * 0.35);
            final double wave2 = math.sin(time * 0.7 - i * 0.18);

            final double amplitude =
                (wave1 * 0.5 + wave2 * 0.5).abs();

            final double barHeight =
                8 + amplitude * envelope * size.height * 0.35;

            final rect = RRect.fromRectAndRadius(
                Rect.fromCenter(
                    center: Offset(x + barWidth / 2, centerY),
                    width: barWidth,
                    height: barHeight,
                ),
                const Radius.circular(4),
            );

            final paint = Paint()
                ..color = color.withValues(
                    alpha: 0.35 + envelope * 0.65,
                );

            canvas.drawRRect(rect, paint);
        }
    }

    @override
    bool shouldRepaint(covariant _VisualizerPainter oldDelegate) {
        return oldDelegate.time != time ||
            oldDelegate.color != color;
    }
}
