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
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionCard(
                      icon: Icons.assignment_ind_outlined,
                      iconColor: const Color(0xFF2196F3),
                      title: '1. Collecte des données personnelles',
                      content:
                          'Nous collectons uniquement les données strictly nécessaires au bon fonctionnement de notre plateforme, selon votre profil :\n\n'
                          '• Pour tous : Nom, prénom, numéro de téléphone, adresse email.\n'
                          '• Acheteurs : Adresses de livraison, historique des commandes, données de paiement (gérées par un prestataire sécurisé, GoDeliver ne stocke pas vos numéros de carte).\n'
                          '• Vendeurs : Nom de la boutique, adresse physique, documents légaux d\'entreprise, coordonnées bancaires (IBAN) pour les reversements.\n'
                          '• Livreurs : Pièce d\'identité, permis de conduire, informations du véhicule, relevé d\'identité bancaire.',
                    ),
                    const SizedBox(height: 16),
                    _buildSectionCard(
                      icon: Icons.my_location_rounded,
                      iconColor: const Color(0xFF00BFA5),
                      title: '2. Utilisation de la géolocalisation',
                      content:
                          'La géolocalisation est le cœur de GoDeliver. Elle nous permet de :\n\n'
                          '• Permettre aux Acheteurs de suivre l\'avancée de leur commande en temps réel.\n'
                          '• Proposer aux Livreurs les missions de livraison les plus proches d\'eux.\n\n'
                          '📍 Spécificité Livreurs : L\'application collecte les données de localisation en arrière-plan (lorsque l\'application est fermée ou non utilisée) uniquement lorsque le Livreur est marqué "En ligne" pour recevoir des courses.',
                    ),
                    const SizedBox(height: 16),
                    _buildSectionCard(
                      icon: Icons.lock_outline_rounded,
                      iconColor: const Color(0xFF7C4DFF),
                      title: '3. Partage et protection des données',
                      content:
                          '• Aucune revente : Vos données personnelles ne seront jamais vendues, louées ou cédées à des tiers à des fins commerciales.\n\n'
                          '• Partage technique : Vos données sont partagées uniquement entre les acteurs de la transaction (ex: le livreur a accès au numéro de l\'acheteur pour l\'appeler en cas de besoin ; le vendeur connaît le nom du livreur).\n\n'
                          '• Sécurité : Nous utilisons des protocoles de chiffrement (SSL/HTTPS) et des serveurs sécurisés pour protéger vos informations contre tout accès non autorisé.',
                    ),
                    const SizedBox(height: 16),
                    _buildSectionCard(
                      icon: Icons.account_box_outlined,
                      iconColor: const Color(0xFFFF9800),
                      title: '4. Durée de conservation et Droits des utilisateurs',
                      content:
                          '• Vos droits : Vous disposez d\'un droit d\'accès, de modification et de suppression de vos données personnelles.\n\n'
                          '• Suppression du compte : Vous pouvez demander la suppression définitive de votre compte et de toutes les données associées à tout moment, directement depuis les paramètres de l\'application ou en écrivant à support@godeliver.com. Vos données seront supprimées sous 30 jours, sauf obligations légales de conservation (facturation, données fiscales).',
                    ),
                    const SizedBox(height: 10),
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
