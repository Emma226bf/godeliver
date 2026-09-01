import 'package:flutter/material.dart';
import '../../models/demande_service.dart';
import '../../services/app_settings.dart';
import '../../l10n/translations.dart';
import '../../theme/app_theme.dart';
import 'nouvelle_demande_screen.dart';

/// Écran principal "Demande de services"
/// Remplace le bouton "Demande de livraison" de l'accueil acheteur.
/// Affiche 4 tuiles de service puis navigue vers le formulaire adapté.
class DemandeServicesScreen extends StatefulWidget {
  const DemandeServicesScreen({super.key});

  @override
  State<DemandeServicesScreen> createState() => _DemandeServicesScreenState();
}

class _DemandeServicesScreenState extends State<DemandeServicesScreen> {
  bool get _isDark => appSettings.isDark;
  Color get _bg    => AppTheme.bgColor(_isDark);
  Color get _card  => AppTheme.cardColor(_isDark);
  Color get _textP => AppTheme.textPrimary(_isDark);
  Color get _textS => AppTheme.textSecondary(_isDark);

  @override
  void initState() {
    super.initState();
    appSettings.addListener(_refresh);
  }

  @override
  void dispose() {
    appSettings.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() { if (mounted) setState(() {}); }

  void _onTypeChoisi(TypeService type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NouvelleDemandeLivraisonScreen(typeService: type),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: _textP, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          appSettings.isFrench ? 'Demande de services' : 'Service request',
          style: TextStyle(color: _textP, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Titre section ──
            Text(
              appSettings.isFrench
                  ? 'Quel service souhaitez-vous ?'
                  : 'What service do you need?',
              style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: _textP),
            ),
            const SizedBox(height: 6),
            Text(
              appSettings.isFrench
                  ? 'Choisissez le type de service qui correspond à votre besoin.'
                  : 'Choose the type of service that matches your need.',
              style: TextStyle(fontSize: 13, color: _textS),
            ),
            const SizedBox(height: 24),

            // ── Les 4 tuiles ──
            _buildTuile(
              type: TypeService.livraisonColis,
              icon: Icons.shopping_bag_rounded,
              gradient: const [Color(0xFF1A56DB), Color(0xFF0EA5E9)],
              titre: appSettings.isFrench ? 'Me faire livrer\nun colis' : 'Get a parcel\ndelivered',
              description: appSettings.isFrench
                  ? 'Recevez votre commande directement chez vous'
                  : 'Receive your order directly at home',
              badge: appSettings.isFrench ? 'Boutique' : 'Shop',
            ),
            const SizedBox(height: 14),

            _buildTuile(
              type: TypeService.envoiColis,
              icon: Icons.send_rounded,
              gradient: const [Color(0xFF7C3AED), Color(0xFFEC4899)],
              titre: appSettings.isFrench ? 'Envoyer\nun colis' : 'Send\na parcel',
              description: appSettings.isFrench
                  ? 'Faites livrer un objet d\'un point A à un point B'
                  : 'Have an item delivered from point A to point B',
              badge: appSettings.isFrench ? 'Assurance dispo' : 'Insurance available',
            ),
            const SizedBox(height: 14),

            _buildTuile(
              type: TypeService.chauffeur,
              icon: Icons.drive_eta_rounded,
              gradient: const [Color(0xFF00897B), Color(0xFF00BFA5)],
              titre: appSettings.isFrench ? 'Rechercher\nun chauffeur' : 'Find\na driver',
              description: appSettings.isFrench
                  ? 'Transport de personnes avec chauffeur certifié'
                  : 'People transport with a certified driver',
              badge: appSettings.isFrench ? 'Permis vérifié' : 'License verified',
            ),
            const SizedBox(height: 14),

            _buildTuile(
              type: TypeService.coursierPied,
              icon: Icons.directions_bus_rounded,
              gradient: const [Color(0xFFF59E0B), Color(0xFFEF4444)],
              titre: appSettings.isFrench ? 'Expédition\nà la gare' : 'Station\nshipping',
              description: appSettings.isFrench
                  ? 'Dépôt, récupération et expédition de colis en gare'
                  : 'Drop-off, pick-up and parcel shipping at the station',
              badge: appSettings.isFrench ? 'Gare & Bus' : 'Station & Bus',
            ),

            const SizedBox(height: 32),

            // ── Info ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1A56DB).withOpacity(0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF1A56DB).withOpacity(0.15)),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline_rounded, color: Color(0xFF1A56DB), size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    appSettings.isFrench
                        ? 'Tous nos acteurs sont vérifiés. Les chauffeurs ont leur permis validé par notre équipe avant d\'apparaître dans la liste.'
                        : 'All our actors are verified. Drivers have their license validated by our team before appearing in the list.',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF1A56DB), height: 1.4),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTuile({
    required TypeService type,
    required IconData icon,
    required List<Color> gradient,
    required String titre,
    required String description,
    required String badge,
  }) {
    return GestureDetector(
      onTap: () => _onTypeChoisi(type),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Cercle décoratif
            Positioned(
              right: -20, top: -20,
              child: Container(
                width: 100, height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.08),
                ),
              ),
            ),
            Positioned(
              right: 30, bottom: -15,
              child: Container(
                width: 60, height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  // Icône
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, color: Colors.white, size: 32),
                  ),
                  const SizedBox(width: 16),

                  // Texte
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badge,
                            style: const TextStyle(
                              color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          titre,
                          style: const TextStyle(
                            color: Colors.white, fontSize: 17,
                            fontWeight: FontWeight.bold, height: 1.2),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85), fontSize: 12, height: 1.3),
                        ),
                      ],
                    ),
                  ),

                  // Flèche
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
