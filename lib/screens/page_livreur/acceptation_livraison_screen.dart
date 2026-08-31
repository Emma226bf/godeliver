import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/alert_media_service.dart';
import '../../utils/responsive_utils.dart';

class AcceptationLivraisonScreen extends StatefulWidget {
  final String orderId;
  final double estGain;
  final double distanceKm;
  final String originName;
  final String originAddress;
  final String destinationName;
  final String destinationAddress;
  final String packageDetails;

  const AcceptationLivraisonScreen({
    super.key,
    required this.orderId,
    required this.estGain,
    required this.distanceKm,
    required this.originName,
    required this.originAddress,
    required this.destinationName,
    required this.destinationAddress,
    required this.packageDetails,
  });

  /// Affiche cette interface sous forme de bottom sheet
  static Future<bool?> show(
    BuildContext context, {
    required String orderId,
    required double estGain,
    required double distanceKm,
    required String originName,
    required String originAddress,
    required String destinationName,
    required String destinationAddress,
    required String packageDetails,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent, // Permet les coins arrondis personnalisés
      barrierColor: const Color(0xD90F172A), // Arrière-plan assombri (Slate 900 à 85% d'opacité)
      enableDrag: false, // L'utilisateur ne peut pas fermer en glissant vers le bas
      isDismissible: false, // L'utilisateur ne peut pas fermer en cliquant à l'extérieur
      builder: (_) => AcceptationLivraisonScreen(
        orderId: orderId,
        estGain: estGain,
        distanceKm: distanceKm,
        originName: originName,
        originAddress: originAddress,
        destinationName: destinationName,
        destinationAddress: destinationAddress,
        packageDetails: packageDetails,
      ),
    );
  }

  @override
  State<AcceptationLivraisonScreen> createState() => _AcceptationLivraisonScreenState();
}

class _AcceptationLivraisonScreenState extends State<AcceptationLivraisonScreen>
    with SingleTickerProviderStateMixin {
  int _secondsRemaining = 30;
  Timer? _countdownTimer;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // 1. Contrôleur d'animation pour l'effet pulsation "breathing" du bouton Accept
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );

    // 2. Démarrer la sonnerie et la vibration
    AlertMediaService.startAlert();

    // 3. Démarrer le compte à rebours de 10 secondes
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      
      setState(() {
        if (_secondsRemaining > 0) {
          _secondsRemaining--;
          
          // Démarrer la pulsation du bouton si on passe sous la barre des 3 secondes
          if (_secondsRemaining <= 3 && !_pulseController.isAnimating) {
            _pulseController.repeat(reverse: true);
          }
        } else {
          _countdownTimer?.cancel();
          _onTimeout();
        }
      });
    });
  }

  @override
  void dispose() {
    // Toujours arrêter les alertes de sonnerie/vibration à la fermeture
    AlertMediaService.stopAlert();
    _countdownTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _onAccept() {
    AlertMediaService.stopAlert();
    Navigator.of(context).pop(true);
  }

  void _onDecline() {
    AlertMediaService.stopAlert();
    Navigator.of(context).pop(false);
  }

  void _onTimeout() {
    AlertMediaService.stopAlert();
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    // Calcul de la progression du compte à rebours
    final double progress = _secondsRemaining / 30.0;

    // Détermination de la taille physique du bouton (s'agrandit dans les 3 dernières secondes)
    final double buttonHeight = _secondsRemaining <= 3 ? 62.0 : 52.0;
    final double buttonFontSize = _secondsRemaining <= 3 ? 18.0 : 16.0;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0C1D33), // Bleu marine sombre (dérivé de primaryBlue)
            Color(0xFF081C26), // Transition progressive
            Color(0xFF042421), // Vert teal sombre (dérivé de primaryTeal)
          ],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Barre de glissement (Drag Handle) ──
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF475569), // Slate 600
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),

              // ── Badge "Nouvelle livraison" ──
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF064E3B), // Dark green translucide
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF059669).withOpacity(0.4),
                  ),
                ),
                child: const Text(
                  'Nouvelle livraison',
                  style: TextStyle(
                    color: Color(0xFF34D399), // Light Emerald
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Compte à rebours circulaire ──
              Stack(
                alignment: Alignment.center,
                children: [
                  // Cercle de fond
                  SizedBox(
                    width: R.avatarR(context, 55) * 2,
                    height: R.avatarR(context, 55) * 2,
                    child: CircularProgressIndicator(
                      value: 1.0,
                      strokeWidth: 6,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        const Color(0xFF334155).withOpacity(0.5), // Slate 700
                      ),
                    ),
                  ),
                  // Cercle de progression actif
                  SizedBox(
                    width: R.avatarR(context, 55) * 2,
                    height: R.avatarR(context, 55) * 2,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 6,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        progress > 0.3
                            ? const Color(0xFF10B981) // Green Emerald
                            : const Color(0xFFEF4444), // Red when urgent
                      ),
                    ),
                  ),
                  // Texte au centre
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$_secondsRemaining',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                        ),
                      ),
                      const Text(
                        's',
                        style: TextStyle(
                          color: Color(0xFF94A3B8), // Slate 400
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Instruction ──
              const Text(
                'Acceptez cette livraison',
                style: TextStyle(
                  color: Color(0xFFE2E8F0), // Slate 200
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),

              // ── Carte Détail Itinéraire (Sombre) ──
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.25), // Semi-transparent pour laisser passer le dégradé de fond
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFF334155).withOpacity(0.4),
                  ),
                ),
                child: Column(
                  children: [
                    // Gain et Distance
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Gain estimé',
                              style: TextStyle(
                                color: Color(0xFF64748B), // Slate 500
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${widget.estGain.toStringAsFixed(0)} FCFA',
                              style: const TextStyle(
                                color: Color(0xFF10B981), // Emerald Green
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'Distance',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${widget.distanceKm.toStringAsFixed(1)} km',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14.0),
                      child: Divider(color: Color(0xFF1E293B)),
                    ),
                    // Détails du Colis
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 2.0),
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6).withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.inventory_2_rounded,
                            color: Color(0xFF3B82F6),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Colis à livrer',
                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.packageDetails.isNotEmpty ? widget.packageDetails : 'Détails non spécifiés',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14.0),
                      child: Divider(color: Color(0xFF1E293B)),
                    ),
                    // Départ (Restaurant / Boutique)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 2.0),
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: Color(0xFFEF4444),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.originName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.originAddress,
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    // Ligne pointillée de transition
                    Padding(
                      padding: const EdgeInsets.only(left: 17.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 2,
                          height: 24,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ),
                    // Arrivée (Client)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 2.0),
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B).withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: Color(0xFFF59E0B),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.destinationName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.destinationAddress,
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Bouton d'action "ACCEPTER" avec pulsation optionnelle ──
              ScaleTransition(
                scale: _secondsRemaining <= 3 ? _pulseAnimation : const AlwaysStoppedAnimation<double>(1.0),
                child: SizedBox(
                  width: double.infinity,
                  height: buttonHeight,
                  child: ElevatedButton(
                    onPressed: _onAccept,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981), // Green Emerald
                      foregroundColor: Colors.white,
                      elevation: _secondsRemaining <= 3 ? 8 : 2,
                      shadowColor: const Color(0xFF10B981).withOpacity(0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: buttonFontSize,
                        letterSpacing: 1.2,
                        color: Colors.white,
                      ),
                      child: const Text('ACCEPTER'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              
              // Option de refus discret si besoin
              TextButton(
                onPressed: _onDecline,
                child: const Text(
                  'Décliner l\'offre',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
