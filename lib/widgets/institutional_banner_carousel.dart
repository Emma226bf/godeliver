import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/supabase_service.dart';

/// Carrousel premium d'annonces institutionnelles payantes.
/// Affiché en haut des pages acheteur et vendeur.
class InstitutionalBannerCarousel extends StatefulWidget {
  const InstitutionalBannerCarousel({super.key});

  @override
  State<InstitutionalBannerCarousel> createState() =>
      _InstitutionalBannerCarouselState();
}

class _InstitutionalBannerCarouselState
    extends State<InstitutionalBannerCarousel>
    with TickerProviderStateMixin {
  List<Map<String, dynamic>> _annonces = [];
  bool _isLoading = true;
  int _currentIndex = 0;
  late PageController _pageController;
  Timer? _timer;
  late AnimationController _dotController;
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _loadAnnonces();
  }

  Future<void> _loadAnnonces() async {
    try {
      final data =
          await SupabaseService.fetchAnnoncesInstitutionnellesActives();
      if (mounted) {
        setState(() {
          _annonces = data;
          _isLoading = false;
        });
        if (data.isNotEmpty) _startTimer();
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _dotController.forward(from: 0);
    if (_annonces.length <= 1) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final next = (_currentIndex + 1) % _annonces.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    _dotController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  Color _parseColor(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  @override
  Widget build(BuildContext context) {
    // ── Loading shimmer ──
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: AnimatedBuilder(
          animation: _shimmerController,
          builder: (_, __) {
            final shimmer = _shimmerController.value;
            return Container(
              height: 140,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment(-1 + shimmer * 3, 0),
                  end: Alignment(1 + shimmer * 3, 0),
                  colors: const [
                    Color(0xFFE8EAF6),
                    Color(0xFFC5CAE9),
                    Color(0xFFE8EAF6),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    if (_annonces.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Label section ──
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1A56DB), Color(0xFF00BFA5)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1A56DB).withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.account_balance,
                        color: Colors.white, size: 11),
                    SizedBox(width: 5),
                    Text(
                      'ANNONCES OFFICIELLES',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (_annonces.length > 1)
                Row(
                  children: [
                    Text(
                      '${_currentIndex + 1}/${_annonces.length}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),

        // ── Carrousel ──
        SizedBox(
          height: 150,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _annonces.length,
            onPageChanged: (i) {
              setState(() => _currentIndex = i);
              _dotController.forward(from: 0);
            },
            itemBuilder: (_, i) => _buildSlide(_annonces[i]),
          ),
        ),

        // ── Indicateurs animés ──
        if (_annonces.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_annonces.length, (i) {
              final isActive = i == _currentIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: isActive ? 22 : 6,
                height: 6,
                decoration: BoxDecoration(
                  gradient: isActive
                      ? const LinearGradient(
                          colors: [Color(0xFF1A56DB), Color(0xFF00BFA5)])
                      : null,
                  color:
                      isActive ? null : const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
        ],
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _buildSlide(Map<String, dynamic> a) {
    final colorDebut =
        _parseColor(a['couleur_debut'] as String?, const Color(0xFF4A148C));
    final colorFin =
        _parseColor(a['couleur_fin'] as String?, const Color(0xFFE91E63));
    final titre =
        (a['titre'] ?? a['institution_nom'] ?? 'Annonce').toString();
    final institution = (a['institution_nom'] ?? '').toString();
    final description = (a['description'] ?? '').toString();
    final imageUrl = a['image_url'] as String?;
    final lienUrl = a['lien_url'] as String?;

    // Initiales de l'institution pour le placeholder
    final initiales = institution.isNotEmpty
        ? institution
            .trim()
            .split(' ')
            .take(2)
            .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
            .join()
        : '?';

    return GestureDetector(
      onTap: lienUrl != null && lienUrl.isNotEmpty
          ? () async {
              final uri = Uri.tryParse(lienUrl);
              if (uri != null) {
                try {
                  await launchUrl(uri,
                      mode: LaunchMode.externalApplication);
                } catch (_) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Impossible d\'ouvrir : $lienUrl'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              }
            }
          : null,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colorDebut, colorFin],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: colorDebut.withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: colorFin.withValues(alpha: 0.2),
              blurRadius: 30,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              // ── Fond image si disponible ──
              if (imageUrl != null && imageUrl.isNotEmpty)
                Positioned.fill(
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  ),
                ),

              // ── Overlay gradient pour lisibilité ──
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colorDebut.withValues(alpha: imageUrl != null ? 0.82 : 0.0),
                        colorFin.withValues(alpha: imageUrl != null ? 0.75 : 0.0),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),

              // ── Décorations géométriques ──
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
              ),
              Positioned(
                left: -15,
                bottom: -40,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
              ),
              // Petits points décoratifs
              ...List.generate(5, (i) {
                final rng = math.Random(i * 7 + 3);
                return Positioned(
                  right: 20.0 + rng.nextDouble() * 60,
                  top: 10.0 + rng.nextDouble() * 80,
                  child: Container(
                    width: 3 + rng.nextDouble() * 4,
                    height: 3 + rng.nextDouble() * 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                );
              }),

              // ── Badge "Publicitaire" ──
              Positioned(
                top: 12,
                right: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 0.8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_rounded,
                          color: Colors.white, size: 10),
                      SizedBox(width: 3),
                      Text(
                        'PUBLICITAIRE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Contenu principal ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // ── Logo / Initiales ──
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: imageUrl != null && imageUrl.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.network(
                                imageUrl,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Center(
                                  child: Text(
                                    initiales,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: colorDebut,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : Center(
                              child: Text(
                                initiales,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: colorDebut,
                                ),
                              ),
                            ),
                    ),

                    const SizedBox(width: 14),

                    // ── Texte ──
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Nom institution
                          if (institution.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                institution.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          const SizedBox(height: 6),

                          // Titre
                          Text(
                            titre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                              shadows: [
                                Shadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),

                          // Description
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 11,
                                height: 1.3,
                              ),
                            ),
                          ],

                          // Bouton "En savoir plus"
                          if (lienUrl != null && lienUrl.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'En savoir plus',
                                    style: TextStyle(
                                      color: colorDebut,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.arrow_forward_rounded,
                                      size: 11, color: colorDebut),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Barre de progression auto-scroll ──
              if (_annonces.length > 1)
                Positioned(
                  bottom: 0,
                  left: 16,
                  right: 16,
                  child: AnimatedBuilder(
                    animation: _dotController,
                    builder: (_, __) {
                      return LinearProgressIndicator(
                        value: _dotController.value,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.white.withValues(alpha: 0.7),
                        ),
                        minHeight: 2,
                        borderRadius: BorderRadius.circular(1),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
