import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/notification_service.dart';
import 'notification_model.dart';
import 'notification_repository.dart';

// ─── Triggers de notifications GoDeliver ─────────────────────────────────────
// Appelé depuis les écrans au moment des actions clés

class NotificationTriggers {
  static final _db = Supabase.instance.client;

  /// Récupère la commande depuis 'livraisons' (table principale) ou 'orders'
  static Future<Map<String, dynamic>?> _getOrderOrLivraison(String orderId) async {
    try {
      final res = await _db
          .from('livraisons')
          .select('acheteur_id, client_id, livreur_id, adresse_arrivee, nom_boutique, montant, montant_total')
          .eq('id', orderId)
          .maybeSingle();
      if (res != null) return res;
    } catch (_) {}

    try {
      final res = await _db
          .from('orders')
          .select('buyer_id, vendeur_id, adresse_livraison, montant, montant_total')
          .eq('id', orderId)
          .maybeSingle();
      if (res != null) return res;
    } catch (_) {}

    return null;
  }

  // ════════════════════════════════════════════════════════════════
  // LIVREUR ACCEPTE UNE DEMANDE
  // ════════════════════════════════════════════════════════════════
  static Future<void> livreurAccepte(String orderId) async {
    final order = await _getOrderOrLivraison(orderId);
    if (order == null) return;

    final buyerId = (order['acheteur_id'] ?? order['client_id'] ?? order['buyer_id'])?.toString();
    final vendeurId = (order['vendeur_id'] ?? order['nom_boutique'])?.toString();

    String nomLivreur = 'Le livreur';
    final currentUserId = _db.auth.currentUser?.id;
    if (currentUserId != null) {
      try {
        final livreur = await _db
            .from('profiles')
            .select('first_name, last_name')
            .eq('id', currentUserId)
            .maybeSingle();
        if (livreur != null) {
          final fn = (livreur['first_name'] ?? '').toString();
          final ln = (livreur['last_name'] ?? '').toString();
          final full = '$fn $ln'.trim();
          if (full.isNotEmpty) nomLivreur = full;
        }
      } catch (_) {}
    }

    // Notifier acheteur
    if (buyerId != null && buyerId.isNotEmpty) {
      await NotificationService.commandeAcceptee(
        acheteurId: buyerId,
        orderId: orderId,
        nomLivreur: nomLivreur,
      );
    }
    // Notifier vendeur
    if (vendeurId != null && vendeurId.isNotEmpty) {
      final montantStr = (order['montant_total'] ?? order['montant'] ?? '--').toString();
      await NotificationService.commandePayee(
        vendeurId: vendeurId,
        orderId: orderId,
        montant: montantStr,
      );
    }
  }

  // ════════════════════════════════════════════════════════════════
  // LIVREUR REFUSE UNE DEMANDE
  // ════════════════════════════════════════════════════════════════
  static Future<void> livreurRefuse(String orderId, {String? raison}) async {
    final order = await _getOrderOrLivraison(orderId);
    if (order == null) return;

    final buyerId = (order['acheteur_id'] ?? order['client_id'] ?? order['buyer_id'])?.toString();
    if (buyerId != null && buyerId.isNotEmpty) {
      await NotificationService.commandeRefusee(
        acheteurId: buyerId,
        orderId: orderId,
        raison: raison,
      );
    }
  }

  // ════════════════════════════════════════════════════════════════
  // LIVREUR MARQUE LIVRAISON TERMINÉE
  // ════════════════════════════════════════════════════════════════
  static Future<void> livraisonTerminee(String orderId) async {
    final order = await _getOrderOrLivraison(orderId);
    if (order == null) return;

    final buyerId = (order['acheteur_id'] ?? order['client_id'] ?? order['buyer_id'])?.toString();
    if (buyerId != null && buyerId.isNotEmpty) {
      await NotificationService.livraisonLivree(
        acheteurId: buyerId,
        orderId: orderId,
      );
    }
  }

  // ════════════════════════════════════════════════════════════════
  // VENDEUR ACCEPTE LA COMMANDE
  // ════════════════════════════════════════════════════════════════
  static Future<void> vendeurAccepte(String orderId, {String? nomBoutique}) async {
    final order = await _getOrderOrLivraison(orderId);
    final buyerId = (order?['acheteur_id'] ?? order?['client_id'] ?? order?['buyer_id'])?.toString();
    if (buyerId != null && buyerId.isNotEmpty) {
      await NotificationRepository.envoyer(
        userId: buyerId,
        titre: 'Commande confirmée ! 🛍️',
        corps: nomBoutique != null && nomBoutique.isNotEmpty
            ? 'La boutique $nomBoutique prépare votre commande.'
            : 'Le vendeur a confirmé et prépare votre commande.',
        type: NotifType.commandeAcceptee,
        referenceId: orderId,
      );
    }
  }

  // ════════════════════════════════════════════════════════════════
  // VENDEUR REFUSE LA COMMANDE
  // ════════════════════════════════════════════════════════════════
  static Future<void> vendeurRefuse(String orderId, {String? raison, String? nomBoutique}) async {
    final order = await _getOrderOrLivraison(orderId);
    final buyerId = (order?['acheteur_id'] ?? order?['client_id'] ?? order?['buyer_id'])?.toString();
    if (buyerId != null && buyerId.isNotEmpty) {
      await NotificationRepository.envoyer(
        userId: buyerId,
        titre: 'Commande non disponible ❌',
        corps: raison ?? 'Votre commande a été refusée par la boutique.',
        type: NotifType.commandeRefusee,
        referenceId: orderId,
      );
    }
  }

  // ════════════════════════════════════════════════════════════════
  // DEMANDE DIRECTE AU LIVREUR CHOISI (sans passer par la DB orders)
  // L'acheteur a sélectionné un livreur → notification ciblée uniquement
  // ════════════════════════════════════════════════════════════════
  static Future<void> demandeDirecte({
    required String orderId,
    required String livreurId,
    required String adresse,
    required String montant,
  }) async {
    // Notifier UNIQUEMENT le livreur ciblé (pas tous les livreurs)
    await NotificationService.nouvelleDemandeLivreur(
      livreurId: livreurId,
      orderId: orderId,
      adresse: adresse,
      montant: montant,
    );
  }

  // ════════════════════════════════════════════════════════════════
  // ACHETEUR SOUMET UNE NOUVELLE DEMANDE DE LIVRAISON
  // ════════════════════════════════════════════════════════════════
  static Future<void> nouvelleDemande({
    required String orderId,
    required String adresse,
    required String montant,
    String? vendeurId,
  }) async {
    // Notifier tous les livreurs
    await NotificationService.nouvelleDemandeLivraison(
      orderId: orderId,
      adresse: adresse,
      montant: montant,
    );
    // Notifier le vendeur si applicable
    if (vendeurId != null) {
      final acheteur = await _db
          .from('profiles')
          .select('first_name, last_name')
          .eq('id', _db.auth.currentUser!.id)
          .maybeSingle();
      final nomAcheteur = acheteur != null
          ? '${acheteur['first_name']} ${acheteur['last_name']}'
          : 'Un acheteur';
      await NotificationService.nouvelleCommande(
        vendeurId: vendeurId,
        orderId: orderId,
        nomAcheteur: nomAcheteur,
        montant: montant,
      );
    }
  }

  // Les e-mails (bienvenue, mot de passe modifié) sont envoyés par Supabase
  // (déclencheurs SQL + Brevo) : l'application n'envoie plus d'e-mail elle-même,
  // sinon chaque utilisateur les recevrait en double.

  // ════════════════════════════════════════════════════════════════
  // BIENVENUE APRÈS CRÉATION DE COMPTE
  // ════════════════════════════════════════════════════════════════
  static Future<void> bienvenue({
    required String userId,
    required String prenom,
    String role = 'acheteur',
    String? email,
  }) async {
    String corps;
    switch (role) {
      case 'livreur':
        corps = 'Bienvenue $prenom ! Votre dossier est en cours de vérification. '
            'Vous pourrez accepter des courses dès validation.';
        break;
      case 'client_vendeur':
        corps = 'Bienvenue $prenom ! Votre boutique a été créée. '
            'Vous pouvez dès maintenant recevoir et gérer vos commandes.';
        break;
      default:
        corps = 'Bienvenue $prenom sur GoDeliver ! '
            'Commandez facilement et suivez vos livraisons en temps réel.';
    }
    // 1. Notification in-app
    try {
      await NotificationRepository.envoyer(
        userId: userId,
        titre: '🎉 Bienvenue sur GoDeliver !',
        corps: corps,
        type: NotifType.bienvenue,
      ).timeout(const Duration(seconds: 4));
    } catch (e) {
      debugPrint('⚠️ Notif in-app bienvenue : $e');
    }
    // L'e-mail de bienvenue est envoyé par Supabase (gd_mail_bienvenue).
  }

  // ════════════════════════════════════════════════════════════════
  // MOT DE PASSE MODIFIÉ
  // ════════════════════════════════════════════════════════════════
  static Future<void> motDePasseModifie(String userId, {String? email}) async {
    // 1. Notification in-app
    try {
      await NotificationRepository.envoyer(
        userId: userId,
        titre: '🔐 Mot de passe modifié',
        corps: 'Votre mot de passe a été changé avec succès. '
            'Si ce n\'était pas vous, contactez-nous immédiatement.',
        type: NotifType.motDePasseModifie,
      ).timeout(const Duration(seconds: 4));
    } catch (e) {
      debugPrint('⚠️ Notif in-app motDePasseModifie : $e');
    }
    // L'e-mail d'alerte est envoyé par Supabase (gd_mail_mot_de_passe_modifie).
  }

  // ════════════════════════════════════════════════════════════════
  // ADMIN : DIFFUSER UN MESSAGE
  // ════════════════════════════════════════════════════════════════
  static Future<void> adminDiffuser({
    required String titre,
    required String corps,
    String? role, // null = tous les rôles
  }) async {
    if (role != null) {
      await NotificationService.messageAdminParRole(
        role: role, titre: titre, corps: corps);
    } else {
      for (final r in ['acheteur', 'livreur', 'vendeur']) {
        await NotificationService.messageAdminParRole(
          role: r, titre: titre, corps: corps);
      }
    }
  }
}