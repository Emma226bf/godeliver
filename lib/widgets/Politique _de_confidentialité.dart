import 'package:flutter/material.dart';

/// Affiche la modal bottom sheet contenant la Politique de Confidentialité de GoDeliver.
void showPrivacyPolicyModal(BuildContext context, {VoidCallback? onAccept}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return Container(
        height: MediaQuery.of(context).size.height * 0.80,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            // Barre de glissement
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 42,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2.5),
              ),
            ),

            // En-tête avec gradient et icône
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00BFA5).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      color: Color(0xFF00BFA5),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Politique de Confidentialité',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                        Text(
                          'GoDeliver — Protection de vos données',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Contenu de la Politique de Confidentialité
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Badge version & date
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00BFA5).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_user_outlined, size: 14, color: Color(0xFF00BFA5)),
                          SizedBox(width: 6),
                          Text(
                            'Version 1.0 — Conforme RGPD, Google Play & App Store',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF00BFA5),
                            ),
                          ),
                        ],
                      ),
                    ),

                    _buildSectionCard(
                      icon: Icons.account_balance_outlined,
                      iconColor: const Color(0xFF1E88E5),
                      title: '1. Responsable du traitement & Champ d\'application',
                      content:
                          'La présente Politique de Confidentialité s\'applique à l\'application mobile GoDeliver et ses services associés. Elle régit la collecte, le traitement et la protection des données personnelles des Acheteurs, Vendeurs et Livreurs partenaires.\n\n'
                          '• Responsable : GoDeliver Services\n'
                          '• Contact DPO : support@godeliver.app\n'
                          '• Engagement : Nous appliquons le principe de minimisation des données et respectons strictement les réglementations sur la vie privée.',
                    ),
                    const SizedBox(height: 14),

                    _buildSectionCard(
                      icon: Icons.assignment_ind_outlined,
                      iconColor: const Color(0xFF2196F3),
                      title: '2. Données personnelles collectées',
                      content:
                          'Nous collectons uniquement les informations indispensables à la fourniture de nos services de commande et livraison :\n\n'
                          '• Données communes : Nom, prénom, numéro de téléphone, adresse e-mail, mot de passe haché et sécurisé, photo de profil (facultative).\n\n'
                          '• Acheteurs : Adresses de livraison, points de repère GPS, historique détaillé des commandes, notes et avis attribués. Données de paiement gérées de bout en bout par un prestataire bancaire certifié (GoDeliver ne stocke aucun numéro de carte).\n\n'
                          '• Vendeurs : Raison sociale, numéro d\'identification fiscale (IFU/RCS), adresse du commerce, catalogue d\'articles et photos, coordonnées bancaires ou Mobile Money pour le versement des ventes.\n\n'
                          '• Livreurs : Documents de vérification d\'identité (CNI/Passeport), permis de conduire, certificat d\'immatriculation du véhicule, coordonnées de versement des gains, historique des courses et évaluations.',
                    ),
                    const SizedBox(height: 14),

                    _buildSectionCard(
                      icon: Icons.my_location_rounded,
                      iconColor: const Color(0xFF00BFA5),
                      title: '3. Géolocalisation (Avant-plan & Arrière-plan)',
                      content:
                          'La géolocalisation est au cœur du fonctionnement de GoDeliver :\n\n'
                          '• Acheteurs (Avant-plan uniquement) : Votre localisation précise est sollicitée lorsque l\'application est active pour afficher les commerces proches et renseigner avec exactitude l\'adresse de livraison.\n\n'
                          '📍 Spécificité Livreurs partenaires (Arrière-plan) : Lorsque le livreur active son statut "En ligne" pour recevoir des courses, GoDeliver collecte les données de géolocalisation en continu, y compris lorsque l\'application est fermée ou en arrière-plan. Cela permet d\'attribuer les courses les plus proches, d\'assurer le suivi en direct pour l\'acheteur et de garantir la sécurité du coursier. Cette collecte cesse immédiatement dès que le livreur passe "Hors ligne".',
                    ),
                    const SizedBox(height: 14),

                    _buildSectionCard(
                      icon: Icons.camera_alt_outlined,
                      iconColor: const Color(0xFF8E24AA),
                      title: '4. Accès caméra, photos & stockage',
                      content:
                          'Sous réserve de votre autorisation explicite :\n\n'
                          '• Caméra & Galerie : Utilisées pour ajouter une photo de profil, importer les photos de produits pour les vendeurs, scanner les documents KYC (pièce d\'identité, permis) et immortaliser une preuve de livraison pour les livreurs.\n\n'
                          '• Stockage local & Fichiers : Utilisé pour la génération et le téléchargement des factures et bons de livraison en format PDF.',
                    ),
                    const SizedBox(height: 14),

                    _buildSectionCard(
                      icon: Icons.fact_check_outlined,
                      iconColor: const Color(0xFF3949AB),
                      title: '5. Finalités et bases légales',
                      content:
                          'Vos informations sont traitées sur les bases légales suivantes :\n\n'
                          '• Exécution du contrat : Traitement des commandes, calcul des trajets, mise en relation acheteur-vendeur-livreur, encaissement et reversement des fonds.\n'
                          '• Consentement : Géolocalisation fine, accès appareil photo et envoi des notifications push (Firebase Cloud Messaging).\n'
                          '• Obligation légale : Conservation des documents comptables, factures et prévention des fraudes.\n'
                          '• Intérêt légitime : Sécurisation de l\'infrastructure, amélioration de la qualité de service et résolution des litiges.',
                    ),
                    const SizedBox(height: 14),

                    _buildSectionCard(
                      icon: Icons.lock_outline_rounded,
                      iconColor: const Color(0xFF7C4DFF),
                      title: '6. Partage et protection (Aucune revente)',
                      content:
                          '• Aucune revente : Vos données ne sont et ne seront JAMAIS vendues, louées ou commercialisées à des tiers publicitaires.\n\n'
                          '• Partage opérationnel nécessaire : L\'acheteur et le livreur ont accès à leurs coordonnées de contact pour assurer la remise du colis. Le vendeur reçoit les éléments de commande nécessaires à la préparation.\n\n'
                          '• Sous-traitants techniques certifiés : Base de données hébergée de manière sécurisée (Supabase), notifications push (Google Firebase FCM), services de cartographie (OpenStreetMap). Tous soumis à des obligations strictes de confidentialité.',
                    ),
                    const SizedBox(height: 14),

                    _buildSectionCard(
                      icon: Icons.security_rounded,
                      iconColor: const Color(0xFF00897B),
                      title: '7. Sécurité et chiffrement des données',
                      content:
                          'Nous déployons les meilleures pratiques de sécurité de l\'industrie :\n\n'
                          '• Chiffrement SSL/TLS systématique pour tous les échanges entre l\'application et nos serveurs.\n'
                          '• Hachage fort des mots de passe.\n'
                          '• Contrôle d\'accès granulaire Row Level Security (RLS) sur Supabase garantissant l\'étanchéité des données entre utilisateurs.',
                    ),
                    const SizedBox(height: 14),

                    _buildSectionCard(
                      icon: Icons.history_toggle_off_rounded,
                      iconColor: const Color(0xFFD81B60),
                      title: '8. Durée de conservation des données',
                      content:
                          '• Données de compte : Conservées tant que votre compte est actif.\n'
                          '• Données de géolocalisation directe : Purgées après clôture de la livraison, seuls les récapitulatifs kilométriques de facturation sont archivés.\n'
                          '• Factures et transactions financières : Archivées 5 à 10 ans conformément aux exigences comptables et fiscales applicables.\n'
                          '• Comptes inactifs : Supprimés ou anonymisés après 24 mois sans activité après notification préalable.',
                    ),
                    const SizedBox(height: 14),

                    _buildSectionCard(
                      icon: Icons.manage_accounts_outlined,
                      iconColor: const Color(0xFFFF9800),
                      title: '9. Vos droits sur vos données personnelles',
                      content:
                          'Conformément aux lois applicables, vous bénéficiez des droits suivants :\n\n'
                          '• Droit d\'accès et de rectification de vos données.\n'
                          '• Droit à l\'effacement ("Droit à l\'oubli").\n'
                          '• Droit à la limitation du traitement et droit d\'opposition.\n'
                          '• Droit à la portabilité des données.\n'
                          '• Droit de révoquer vos consentements (géolocalisation, notifications) à tout instant dans les paramètres de votre téléphone.',
                    ),
                    const SizedBox(height: 14),

                    _buildSectionCard(
                      icon: Icons.delete_forever_outlined,
                      iconColor: const Color(0xFFE53935),
                      title: '10. Suppression du compte et des données',
                      content:
                          'Conformément aux directives de Google Play et d\'Apple :\n\n'
                          '• Vous pouvez demander la suppression immédiate et définitive de votre compte depuis l\'application (Paramètres > Sécurité > Supprimer mon compte) ou par e-mail à support@godeliver.app.\n\n'
                          '• Vos données personnelles seront définitivement purgées sous 30 jours, à l\'exception exclusive des pièces comptables requises par la loi.',
                    ),
                    const SizedBox(height: 14),

                    _buildSectionCard(
                      icon: Icons.mark_email_read_outlined,
                      iconColor: const Color(0xFF43A047),
                      title: '11. Contact, DPO et Réclamations',
                      content:
                          'Pour toute question relative à vos données personnelles ou pour exercer vos droits :\n\n'
                          '• E-mail officiel : support@godeliver.app\n'
                          '• Objet : "Protection des Données Personnelles"\n'
                          '• Délai de réponse garanti : Sous 30 jours ouvrés.',
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            // Bouton fixe au bas
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00BFA5),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      if (onAccept != null) onAccept();
                      Navigator.pop(context);
                    },
                    child: const Text(
                      'J\'ai lu et j\'accepte',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

Widget _buildSectionCard({
  required IconData icon,
  required Color iconColor,
  required String title,
  required String content,
}) {
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          content,
          style: const TextStyle(
            fontSize: 12.5,
            color: Color(0xFF475569),
            height: 1.45,
          ),
        ),
      ],
    ),
  );
}

/// Carte interactive d'acceptation de la Politique de Confidentialité
class TermsAndPrivacyTile extends StatelessWidget {
  final bool accepted;
  final ValueChanged<bool> onChanged;

  const TermsAndPrivacyTile({
    super.key,
    required this.accepted,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!accepted),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: accepted
              ? const Color(0xFF00BFA5).withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: accepted
                ? const Color(0xFF00BFA5)
                : const Color(0xFFCBD5E1),
            width: accepted ? 1.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Checkbox personnalisé
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                gradient: accepted
                    ? const LinearGradient(
                        colors: [Color(0xFF00BFA5), Color(0xFF1A56DB)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: accepted ? null : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: accepted
                    ? null
                    : Border.all(color: const Color(0xFF94A3B8), width: 1.8),
              ),
              child: accepted
                  ? const Icon(Icons.check_rounded,
                      color: Colors.white, size: 15)
                  : null,
            ),
            const SizedBox(width: 12),

            // Texte et Lien
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(
                    color: Color(0xFF334155),
                    fontSize: 12,
                    height: 1.35,
                  ),
                  children: [
                    const TextSpan(text: "J'accepte la "),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: GestureDetector(
                        onTap: () => showPrivacyPolicyModal(
                          context,
                          onAccept: () => onChanged(true),
                        ),
                        child: const Text(
                          "Politique de Confidentialité",
                          style: TextStyle(
                            color: Color(0xFF1A56DB),
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                    const TextSpan(text: " de GoDeliver"),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 6),
            Icon(
              Icons.shield_outlined,
              size: 18,
              color: accepted ? const Color(0xFF00BFA5) : const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}
