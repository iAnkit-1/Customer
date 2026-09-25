import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/features/navigation/presentation/screens/main_navigation_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _mainAnimController;
  late AnimationController _floatingController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // Main entrance animation
    _mainAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainAnimController,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainAnimController,
        curve: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
      ),
    );

    _pulseAnimation = Tween<double>(begin: 0.98, end: 1.03).animate(
      CurvedAnimation(
        parent: _mainAnimController,
        curve: const Interval(0.6, 1.0, curve: Curves.easeInOut),
      ),
    );

    // Continuous subtle floating & breathing animation
    _floatingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _mainAnimController.forward();

    // Check 7-day session validity asynchronously during splash duration
    ApiService.checkAndValidate7DaySession();

    // Seamless navigation to Main App
    Timer(const Duration(milliseconds: 3200), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => const MainNavigationScreen(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 700),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _mainAnimController.dispose();
    _floatingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFFC00A2C),
      body: Stack(
        children: [
          // 1. Rich Crimson / Ruby Red Gradient Background
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF8F0620), // Deep ruby velvet
                    Color(0xFFB70829), // Rich crimson
                    Color(0xFFD40B34), // Vibrant rose red
                    Color(0xFFB50727), // Deep bottom crimson
                  ],
                  stops: [0.0, 0.35, 0.7, 1.0],
                ),
              ),
            ),
          ),

          // 2. Bottom Wave Curves
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: size.height * 0.22,
            child: CustomPaint(
              painter: _BottomWavesPainter(),
            ),
          ),

          // 3. Top-Right Corner Floral Bloom
          Positioned(
            top: -20,
            right: -25,
            width: 220,
            height: 220,
            child: AnimatedBuilder(
              animation: _floatingController,
              builder: (context, child) {
                final offset = math.sin(_floatingController.value * math.pi) * 4;
                return Transform.translate(
                  offset: Offset(offset, -offset),
                  child: CustomPaint(
                    painter: _TopRightFlowerPainter(),
                  ),
                );
              },
            ),
          ),

          // 4. Bottom-Left Corner Floral Bloom
          Positioned(
            bottom: -25,
            left: -25,
            width: 230,
            height: 230,
            child: AnimatedBuilder(
              animation: _floatingController,
              builder: (context, child) {
                final offset = math.sin(_floatingController.value * math.pi) * 5;
                return Transform.translate(
                  offset: Offset(-offset, offset),
                  child: CustomPaint(
                    painter: _BottomLeftFlowerPainter(),
                  ),
                );
              },
            ),
          ),

          // 5. Drifting Petals in Background
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _floatingController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _FloatingPetalsPainter(
                    animationValue: _floatingController.value,
                  ),
                );
              },
            ),
          ),

          // 6. Central Brand Identity & Loading Indicator
          SafeArea(
            child: Center(
              child: AnimatedBuilder(
                animation: _mainAnimController,
                builder: (context, child) {
                  return FadeTransition(
                    opacity: _fadeAnimation,
                    child: Transform.scale(
                      scale: _scaleAnimation.value,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Spacer(flex: 3),

                          // Real Flower Studio Logo
                          Transform.scale(
                            scale: _pulseAnimation.value,
                            child: Container(
                              width: 140,
                              height: 140,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Image.asset(
                                'assets/images/logo.png',
                                width: 140,
                                height: 140,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return CustomPaint(
                                    painter: _CentralFlowerEmblemPainter(),
                                  );
                                },
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // FLOWER
                          Text(
                            'FLOWER',
                            style: GoogleFonts.cinzel(
                              fontSize: 42,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 4.5,
                              height: 1.0,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 6),

                          // — S T U D I O — in matching Logo Leaf Green Shade
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 36,
                                height: 1.5,
                                color: const Color(0xFF76C043),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'S T U D I O',
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF76C043), // Vivid green shade matching logo leaf
                                    letterSpacing: 8.0,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black.withValues(alpha: 0.25),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Container(
                                width: 36,
                                height: 1.5,
                                color: const Color(0xFF76C043),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Bouquets • Hampers • Cakes • Plants • Gifts
                          Text(
                            'Bouquets   •   Hampers   •   Cakes   •   Plants   •   Gifts',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                              color: Colors.white.withValues(alpha: 0.9),
                              letterSpacing: 1.2,
                            ),
                          ),

                          const SizedBox(height: 38),

                          // FRESH FLOWERS
                          Text(
                            'FRESH FLOWERS',
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.85),
                              letterSpacing: 4.0,
                            ),
                          ),

                          const SizedBox(height: 2),

                          // for a brighter day (Cursive)
                          Text(
                            'for a brighter day',
                            style: GoogleFonts.greatVibes(
                              fontSize: 30,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                              letterSpacing: 1.5,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),

                          // Filigree Floral Divider
                          SizedBox(
                            width: 140,
                            height: 16,
                            child: CustomPaint(
                              painter: _FiligreeDividerPainter(),
                            ),
                          ),

                          const Spacer(flex: 3),

                          // Circular Progress Loader
                          SizedBox(
                            width: 38,
                            height: 38,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.8,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white.withValues(alpha: 0.95),
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // LOADING...
                          Text(
                            'LOADING...',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.85),
                              letterSpacing: 4.0,
                            ),
                          ),

                          const Spacer(flex: 1),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// CUSTOM PAINTERS FOR PREMIUM VECTOR FLOWER ARTWORK
// ═══════════════════════════════════════════════════════════════

/// Central 3D Tulip Emblem with magenta petals and emerald curved leaves
class _CentralFlowerEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Drop shadow under the flower
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(Offset(cx, cy + 18), 36, shadowPaint);

    // 1. Left Leaf
    final leftLeafPath = Path()
      ..moveTo(cx - 2, cy + 50)
      ..cubicTo(cx - 18, cy + 38, cx - 42, cy + 22, cx - 44, cy - 2)
      ..cubicTo(cx - 36, cy + 14, cx - 22, cy + 28, cx - 1, cy + 26)
      ..close();

    final leftLeafPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF81C784), Color(0xFF388E3C), Color(0xFF1B5E20)],
      ).createShader(Rect.fromLTWH(cx - 45, cy - 5, 45, 55));
    canvas.drawPath(leftLeafPath, leftLeafPaint);

    // 2. Right Leaf
    final rightLeafPath = Path()
      ..moveTo(cx + 2, cy + 50)
      ..cubicTo(cx + 18, cy + 40, cx + 42, cy + 26, cx + 45, cy + 4)
      ..cubicTo(cx + 36, cy + 18, cx + 20, cy + 30, cx + 1, cy + 28)
      ..close();

    final rightLeafPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF81C784), Color(0xFF43A047), Color(0xFF2E7D32)],
      ).createShader(Rect.fromLTWH(cx, cy, 45, 50));
    canvas.drawPath(rightLeafPath, rightLeafPaint);

    // 3. Center Stem & Inner Leaf
    final centerStemPath = Path()
      ..moveTo(cx - 4, cy + 52)
      ..cubicTo(cx - 10, cy + 34, cx - 8, cy + 14, cx - 4, cy - 6)
      ..cubicTo(cx + 2, cy + 12, cx + 5, cy + 32, cx + 2, cy + 52)
      ..close();

    final centerStemPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFA5D6A7), Color(0xFF4CAF50), Color(0xFF1B5E20)],
      ).createShader(Rect.fromLTWH(cx - 10, cy - 10, 20, 65));
    canvas.drawPath(centerStemPath, centerStemPaint);

    // 4. Back Center Petal
    final backPetalPath = Path()
      ..moveTo(cx, cy + 14)
      ..cubicTo(cx - 24, cy - 10, cx - 18, cy - 44, cx, cy - 58)
      ..cubicTo(cx + 18, cy - 44, cx + 24, cy - 10, cx, cy + 14)
      ..close();

    final backPetalPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFF4081), Color(0xFFE91E63), Color(0xFF880E4F)],
      ).createShader(Rect.fromLTWH(cx - 25, cy - 60, 50, 75));
    canvas.drawPath(backPetalPath, backPetalPaint);

    // 5. Left Front Petal
    final leftPetalPath = Path()
      ..moveTo(cx - 2, cy + 16)
      ..cubicTo(cx - 36, cy + 8, cx - 48, cy - 24, cx - 26, cy - 42)
      ..cubicTo(cx - 20, cy - 24, cx - 6, cy - 10, cx + 10, cy - 4)
      ..cubicTo(cx + 6, cy + 10, cx + 2, cy + 14, cx - 2, cy + 16)
      ..close();

    final leftPetalPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFF80AB), Color(0xFFF06292), Color(0xFFC2185B), Color(0xFF880E4F)],
      ).createShader(Rect.fromLTWH(cx - 48, cy - 45, 60, 65));
    canvas.drawPath(leftPetalPath, leftPetalPaint);

    // 6. Right Front Petal
    final rightPetalPath = Path()
      ..moveTo(cx + 2, cy + 16)
      ..cubicTo(cx + 36, cy + 8, cx + 48, cy - 24, cx + 26, cy - 42)
      ..cubicTo(cx + 20, cy - 24, cx + 6, cy - 10, cx - 10, cy - 4)
      ..cubicTo(cx - 6, cy + 10, cx - 2, cy + 14, cx + 2, cy + 16)
      ..close();

    final rightPetalPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFFFF4081), Color(0xFFE91E63), Color(0xFFAD1457), Color(0xFF4A0023)],
      ).createShader(Rect.fromLTWH(cx - 10, cy - 45, 60, 65));
    canvas.drawPath(rightPetalPath, rightPetalPaint);

    // 7. Subtle highlight glow along petal edge
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final highlightPath = Path()
      ..moveTo(cx - 24, cy - 40)
      ..cubicTo(cx - 40, cy - 22, cx - 30, cy + 4, cx - 2, cy + 14);
    canvas.drawPath(highlightPath, highlightPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Lush corner flower bloom at top right
class _TopRightFlowerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;

    // Deep leaf background
    final leafPaint1 = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF81C784), Color(0xFF2E7D32), Color(0xFF1B5E20)],
      ).createShader(Rect.fromLTWH(w - 120, 0, 120, 120));

    final leaf1 = Path()
      ..moveTo(w - 90, 0)
      ..cubicTo(w - 140, 30, w - 160, 80, w - 130, 110)
      ..cubicTo(w - 80, 80, w - 50, 40, w, 30)
      ..close();
    canvas.drawPath(leaf1, leafPaint1);

    final leafPaint2 = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFA5D6A7), Color(0xFF43A047), Color(0xFF1B5E20)],
      ).createShader(Rect.fromLTWH(w - 80, 50, 80, 120));

    final leaf2 = Path()
      ..moveTo(w, 70)
      ..cubicTo(w - 30, 120, w - 40, 160, w - 20, 190)
      ..cubicTo(w, 150, w + 20, 110, w, 70)
      ..close();
    canvas.drawPath(leaf2, leafPaint2);

    // Petal 1
    final petalPaint1 = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFF80AB), Color(0xFFE91E63), Color(0xFF880E4F)],
      ).createShader(Rect.fromLTWH(w - 140, 0, 140, 140));

    final petal1 = Path()
      ..moveTo(w, 0)
      ..cubicTo(w - 80, 0, w - 130, 50, w - 100, 100)
      ..cubicTo(w - 60, 90, w - 20, 70, w, 50)
      ..close();
    canvas.drawPath(petal1, petalPaint1);

    // Petal 2
    final petalPaint2 = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFF4081), Color(0xFFC2185B), Color(0xFF4A0023)],
      ).createShader(Rect.fromLTWH(w - 100, 0, 100, 120));

    final petal2 = Path()
      ..moveTo(w, 0)
      ..cubicTo(w - 40, 20, w - 80, 60, w - 50, 110)
      ..cubicTo(w - 20, 90, w, 60, w, 0)
      ..close();
    canvas.drawPath(petal2, petalPaint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Lush corner flower bloom at bottom left
class _BottomLeftFlowerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;

    // Green leaves
    final leafPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF81C784), Color(0xFF388E3C), Color(0xFF1B5E20)],
      ).createShader(Rect.fromLTWH(0, h - 180, 160, 180));

    final leaf1 = Path()
      ..moveTo(0, h - 80)
      ..cubicTo(30, h - 140, 90, h - 160, 140, h - 130)
      ..cubicTo(90, h - 90, 50, h - 50, 0, h - 30)
      ..close();
    canvas.drawPath(leaf1, leafPaint);

    final leaf2 = Path()
      ..moveTo(50, h)
      ..cubicTo(120, h - 30, 160, h - 50, 190, h - 20)
      ..cubicTo(140, h, 100, h + 20, 50, h)
      ..close();
    canvas.drawPath(leaf2, leafPaint);

    // Layered rose petals
    final petalPaint1 = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFF80AB), Color(0xFFF06292), Color(0xFFC2185B), Color(0xFF880E4F)],
      ).createShader(Rect.fromLTWH(0, h - 150, 150, 150));

    final petal1 = Path()
      ..moveTo(0, h)
      ..cubicTo(0, h - 90, 50, h - 140, 110, h - 100)
      ..cubicTo(90, h - 60, 60, h - 20, 0, h)
      ..close();
    canvas.drawPath(petal1, petalPaint1);

    final petalPaint2 = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFF4081), Color(0xFFE91E63), Color(0xFF880E4F)],
      ).createShader(Rect.fromLTWH(0, h - 120, 130, 120));

    final petal2 = Path()
      ..moveTo(0, h)
      ..cubicTo(20, h - 60, 60, h - 90, 110, h - 50)
      ..cubicTo(80, h - 20, 40, h, 0, h)
      ..close();
    canvas.drawPath(petal2, petalPaint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Floating realistic rose petals in the air
class _FloatingPetalsPainter extends CustomPainter {
  final double animationValue;

  _FloatingPetalsPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final sway = math.sin(animationValue * math.pi) * 6;

    // Petal 1: Top-Left
    _drawPetal(
      canvas,
      Offset(w * 0.15 + sway, h * 0.16 - sway),
      size: 28,
      rotation: -0.45 + (animationValue * 0.08),
      color: const Color(0xFFFF80AB),
      shadowColor: Colors.black.withValues(alpha: 0.18),
    );

    // Petal 2: Mid-Right
    _drawPetal(
      canvas,
      Offset(w * 0.84 - sway, h * 0.28 + sway),
      size: 34,
      rotation: 0.55 - (animationValue * 0.06),
      color: const Color(0xFFF48FB1),
      shadowColor: Colors.black.withValues(alpha: 0.2),
    );

    // Petal 3: Mid-Left
    _drawPetal(
      canvas,
      Offset(w * 0.18 - sway, h * 0.74 + sway),
      size: 36,
      rotation: 0.65 + (animationValue * 0.05),
      color: const Color(0xFFFF80AB),
      shadowColor: Colors.black.withValues(alpha: 0.22),
    );

    // Petal 4: Bottom-Right
    _drawPetal(
      canvas,
      Offset(w * 0.88 + sway, h * 0.80 - sway),
      size: 30,
      rotation: -0.60 + (animationValue * 0.07),
      color: const Color(0xFFF06292),
      shadowColor: Colors.black.withValues(alpha: 0.18),
    );
  }

  void _drawPetal(
    Canvas canvas,
    Offset center, {
    required double size,
    required double rotation,
    required Color color,
    required Color shadowColor,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    // Soft drop shadow
    final shadowPaint = Paint()
      ..color = shadowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final petalPath = Path()
      ..moveTo(0, -size / 2)
      ..cubicTo(size * 0.55, -size * 0.4, size * 0.65, size * 0.3, 0, size * 0.5)
      ..cubicTo(-size * 0.65, size * 0.3, -size * 0.55, -size * 0.4, 0, -size / 2)
      ..close();

    canvas.drawPath(petalPath.shift(const Offset(2, 4)), shadowPaint);

    // Gradient Petal Body
    final petalPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.95),
          color,
          const Color(0xFFAD1457).withValues(alpha: 0.9),
        ],
      ).createShader(Rect.fromLTWH(-size / 2, -size / 2, size, size));

    canvas.drawPath(petalPath, petalPaint);

    // Delicate highlight stroke
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final highlightPath = Path()
      ..moveTo(0, -size / 2)
      ..cubicTo(size * 0.45, -size * 0.35, size * 0.5, size * 0.15, 0, size * 0.45);

    canvas.drawPath(highlightPath, highlightPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FloatingPetalsPainter oldDelegate) => true;
}

/// Layered Wave curves at bottom
class _BottomWavesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Wave 1: Background Soft Wave
    final wave1 = Path()
      ..moveTo(0, h * 0.5)
      ..cubicTo(w * 0.35, h * 0.25, w * 0.65, h * 0.75, w, h * 0.4)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final wavePaint1 = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFB00727).withValues(alpha: 0.6),
          const Color(0xFF8B051D),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(wave1, wavePaint1);

    // Wave 2: Foreground Smooth Wave
    final wave2 = Path()
      ..moveTo(0, h * 0.65)
      ..cubicTo(w * 0.3, h * 0.85, w * 0.7, h * 0.35, w, h * 0.55)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final wavePaint2 = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF9E0622),
          Color(0xFF7A0419),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(wave2, wavePaint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Filigree decorative line with center floral leaf
class _FiligreeDividerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Left curved flourish
    final leftPath = Path()
      ..moveTo(10, cy)
      ..cubicTo(cx * 0.4, cy - 3, cx * 0.7, cy + 3, cx - 14, cy);
    canvas.drawPath(leftPath, linePaint);

    // Right curved flourish
    final rightPath = Path()
      ..moveTo(cx + 14, cy)
      ..cubicTo(cx + (cx * 0.3), cy + 3, cx + (cx * 0.6), cy - 3, size.width - 10, cy);
    canvas.drawPath(rightPath, linePaint);

    // Center dual-leaf emblem
    final leafPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;

    // Left little leaf
    final lLeaf = Path()
      ..moveTo(cx, cy + 4)
      ..cubicTo(cx - 6, cy + 2, cx - 8, cy - 4, cx - 2, cy - 6)
      ..cubicTo(cx, cy - 3, cx, cy + 2, cx, cy + 4)
      ..close();
    canvas.drawPath(lLeaf, leafPaint);

    // Right little leaf
    final rLeaf = Path()
      ..moveTo(cx, cy + 4)
      ..cubicTo(cx + 6, cy + 2, cx + 8, cy - 4, cx + 2, cy - 6)
      ..cubicTo(cx, cy - 3, cx, cy + 2, cx, cy + 4)
      ..close();
    canvas.drawPath(rLeaf, leafPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
