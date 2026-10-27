import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'page_connexion/welcome_screen.dart';
import 'page_acheteur/home_acheteur_screen.dart';
import 'page_livreur/home_livreur_screen.dart';
import 'page_vendeur/home_vendeur_screen.dart';
import 'admin_dashboard_screen.dart';
import 'page_admin/super_admin_dashboard_screen.dart';

/// Splash Screen GoDeliver :
/// Le livreur du logo (logo_scooter.png) anime et roule sur le goudron.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Le scooter entre depuis la gauche et s'arrête au centre
  late AnimationController _entryController;
  // La route qui défile sous les roues
  late AnimationController _roadController;
  // Petit rebond vertical (suspension)
  late AnimationController _bounceController;
  // Halo lumineux et titre UI
  late AnimationController _uiController;

  late Animation<double> _entryX;      // position horizontale du scooter
  late Animation<double> _uiFade;      // apparition du titre et barre

  String _loadingStatus = 'Livreur en route...';
  double _progressValue = 0.15;

  @override
  void initState() {
    super.initState();

    // Entrée : de hors écran gauche (-1.2) vers centre (0.0) en 2s
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _entryX = Tween<double>(begin: -1.3, end: 0.0).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
    );

    // Route défilante : vitesse rapide au début, ralentit avec le scooter
    _roadController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    )..repeat();

    // Rebond vertical (suspension moto) : 3.5px d'oscillation
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..repeat(reverse: true);

    // UI (titre + barre) fade-in après l'arrivée du scooter
    _uiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _uiFade = CurvedAnimation(
      parent: _uiController,
      curve: Curves.easeIn,
    );

    // Séquence : scooter entre → titre apparaît
    _entryController.forward().then((_) {
      _uiController.forward();
      // Ralentir la route une fois arrêté
      _roadController.stop();
    });

    _startInitialization();
  }

  @override
  void dispose() {
    _entryController.dispose();
    _roadController.dispose();
    _bounceController.dispose();
    _uiController.dispose();
    super.dispose();
  }

  Future<void> _startInitialization() async {
    try {
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      setState(() {
        _loadingStatus = 'Vérification du compte...';
        _progressValue = 0.55;
      });

      final user = SupabaseService.client.auth.currentUser;

      await Future.delayed(const Duration(milliseconds: 1500));
      if (!mounted) return;

      setState(() {
        _loadingStatus = 'Arrivée à destination !';
        _progressValue = 1.0;
      });

      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;

      if (user == null) {
        _navigateTo(const WelcomeScreen());
        return;
      }

      final email = user.email?.toLowerCase() ?? '';
      String? adminLevel;
      try {
        final adminRow = await SupabaseService.client
            .from('admins')
            .select('admin_level')
            .eq('email', email)
            .maybeSingle();
        adminLevel = adminRow?['admin_level'] as String?;
      } catch (e) {
        debugPrint('Splash admin check: $e');
      }

      if (!mounted) return;

      if (adminLevel != null) {
        if (adminLevel == 'super_admin') {
          _navigateTo(const SuperAdminDashboardScreen());
        } else {
          _navigateTo(AdminDashboardScreen(adminLevel: adminLevel));
        }
        return;
      }

      final profile = await SupabaseService.getProfile();
      if (!mounted) return;

      final role = profile?['role'] as String? ?? '';
      switch (role) {
        case 'livreur':
          _navigateTo(const HomeLivreurScreen());
          break;
        case 'client_vendeur':
          _navigateTo(const HomeVendeurScreen());
          break;
        default:
          _navigateTo(const HomeAcheteurScreen());
      }
    } catch (e) {
      debugPrint('Splash navigation error: $e');
      if (mounted) _navigateTo(const WelcomeScreen());
    }
  }

  void _navigateTo(Widget screen) {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // Taille du scooter : adaptatif selon la largeur d'écran
    final scooterW = (size.width * 0.65).clamp(200.0, 340.0);
    final scooterH = scooterW * 0.7;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1E),
      body: Stack(
        children: [
          // ── Fond dégradé nuit sombre ──
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF0A0F1E),
                    Color(0xFF0D1B2A),
                    Color(0xFF0A2540),
                    Color(0xFF001A30),
                  ],
                  stops: [0.0, 0.4, 0.75, 1.0],
                ),
              ),
            ),
          ),

          // ── Étoiles déco en fond ──
          for (int i = 0; i < 22; i++)
            Positioned(
              top: (math.sin(i * 1.7 + 0.5) * 0.5 + 0.5) * size.height * 0.6,
              left: (math.cos(i * 1.1) * 0.5 + 0.5) * size.width,
              child: Container(
                width: i % 4 == 0 ? 3 : 2,
                height: i % 4 == 0 ? 3 : 2,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.3 + (i % 4) * 0.15),
                  shape: BoxShape.circle,
                ),
              ),
            ),

          // ── Halo de lumière derrière le scooter ──
          AnimatedBuilder(
            animation: _entryController,
            builder: (context, child) {
              final cx = size.width / 2 + _entryX.value * size.width;
              final bottomY = size.height * 0.72;
              final isNearCenter = _entryX.value > -0.15;
              return Positioned(
                left: cx - 120,
                top: bottomY - scooterH - 40,
                child: AnimatedOpacity(
                  opacity: isNearCenter ? 0.55 : 0.0,
                  duration: const Duration(milliseconds: 400),
                  child: Container(
                    width: 240,
                    height: 160,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(120),
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF00E5FF).withValues(alpha: 0.3),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

          // ── Route défilante ──
          Positioned(
            bottom: size.height * 0.22,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _roadController,
              builder: (context, child) {
                return CustomPaint(
                  size: Size(size.width, 45),
                  painter: RoadPainter(progress: _roadController.value),
                );
              },
            ),
          ),

          // ── Scooter animé (image du logo) ──
          AnimatedBuilder(
            animation: Listenable.merge([_entryController, _bounceController]),
            builder: (context, child) {
              final cx = size.width / 2 + _entryX.value * size.width;
              final bounceY =
                  math.sin(_bounceController.value * math.pi) * 3.5;
              // Lignes de vitesse traînantes pendant l'entrée
              final isMoving = _entryX.value < -0.05;

              return Positioned(
                left: cx - scooterW / 2,
                bottom: size.height * 0.22,
                child: Transform.translate(
                  offset: Offset(0, bounceY),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Lignes de vitesse (côté gauche de la moto)
                      if (isMoving)
                        Positioned(
                          left: 0,
                          top: scooterH * 0.3,
                          child: CustomPaint(
                            size: Size(scooterW * 0.35, scooterH * 0.5),
                            painter: SpeedLinesPainter(
                              progress: _roadController.value,
                            ),
                          ),
                        ),

                      // Image du livreur (logo_scooter.png)
                      Image.asset(
                        'assets/logo_scooter.png',
                        width: scooterW,
                        height: scooterH,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          // Fallback si l'image ne charge pas
                          return Image.asset(
                            'assets/logo_transparent.png',
                            width: scooterW,
                            height: scooterH,
                            fit: BoxFit.contain,
                            errorBuilder: (ctx, err, st) => const Icon(
                              Icons.two_wheeler_rounded,
                              size: 120,
                              color: Color(0xFF00E5FF),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),


          // ── Barre de chargement & Statut (en bas) ──
          Positioned(
            bottom: size.height * 0.06,
            left: 48,
            right: 48,
            child: FadeTransition(
              opacity: _uiFade,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: 5,
                      child: TweenAnimationBuilder<double>(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOut,
                        tween: Tween<double>(begin: 0.1, end: _progressValue),
                        builder: (context, value, child) {
                          return LinearProgressIndicator(
                            value: value,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.1),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF00E5A0),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Row(
                      key: ValueKey(_loadingStatus),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.two_wheeler_rounded,
                          size: 15,
                          color: Color(0xFF00E5A0),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _loadingStatus,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.7),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'GoDeliver Express • v1.0.0',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white.withValues(alpha: 0.25),
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Painter : Route asphaltée avec bandes discontinues
// ─────────────────────────────────────────────────────────
class RoadPainter extends CustomPainter {
  final double progress;

  RoadPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    // Asphalte
    final roadPaint = Paint()
      ..color = const Color(0xFF1C2A3A)
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), roadPaint);

    // Bord supérieur lumineux
    canvas.drawLine(
      Offset.zero,
      Offset(size.width, 0),
      Paint()
        ..color = const Color(0xFF00E5A0).withValues(alpha: 0.5)
        ..strokeWidth = 2.5,
    );

    // Bandes discontinues au milieu
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    const dashW = 30.0;
    const gap = 22.0;
    final total = dashW + gap;
    final startX = -(progress * total);
    final midY = size.height * 0.55;

    for (double x = startX; x < size.width + total; x += total) {
      final x1 = x.clamp(0.0, size.width);
      final x2 = (x + dashW).clamp(0.0, size.width);
      if (x2 > x1) {
        canvas.drawLine(Offset(x1, midY), Offset(x2, midY), dashPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant RoadPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ─────────────────────────────────────────────────────────
// Painter : Lignes de vitesse traînantes
// ─────────────────────────────────────────────────────────
class SpeedLinesPainter extends CustomPainter {
  final double progress;

  SpeedLinesPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final positions = [
      (0.15, 0.25, 0.40),
      (0.30, 0.50, 0.30),
      (0.55, 0.75, 0.20),
    ];

    for (final (yRatio, lenRatio, alpha) in positions) {
      final y = size.height * yRatio;
      final lineW = size.width * lenRatio;
      final ox = (progress * 20) % size.width;

      canvas.drawLine(
        Offset(ox, y),
        Offset(ox + lineW, y),
        Paint()
          ..color = Colors.white.withValues(alpha: alpha)
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant SpeedLinesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
