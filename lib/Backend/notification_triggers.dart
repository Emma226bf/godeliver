import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/notification_service.dart';

// ─── Triggers de notifications GoDeliver ─────────────────────────────────────
// Appelé depuis les écrans au moment des actions clés

class NotificationTriggers {
  static final _db = Supabase.instance.client;

  // ════════════════════════════════════════════════════════════════
  // LIVREUR ACCEPTE UNE DEMANDE
  // ════════════════════════════════════════════════════════════════
  static Future<void> livreurAccepte(String orderId) async {
    final order = await _db
        .from('orders')
        .select('buyer_id, vendeur_id, adresse_livraison')
        .eq('id', orderId)
        .maybeSingle();
    if (order == null) return;

    final livreur = await _db
        .from('profiles')
        .select('first_name, last_name')
        .eq('id', _db.auth.currentUser!.id)
        .maybeSingle();
    final nomLivreur = livreur != null
        ? '${livreur['first_name']} ${livreur['last_name']}'
        : 'Le livreur';

    // Notifier acheteur
    if (order['buyer_id'] != null) {
      await NotificationService.commandeAcceptee(
        acheteurId: order['buyer_id'] as String,
        orderId: orderId,
        nomLivreur: nomLivreur,
      );
    }
    // Notifier vendeur
    if (order['vendeur_id'] != null) {
      await NotificationService.commandePayee(
        vendeurId: order['vendeur_id'] as String,
        orderId: orderId,
        montant: '--',
      );
    }
  }

  // ════════════════════════════════════════════════════════════════
  // LIVREUR REFUSE UNE DEMANDE
  // ════════════════════════════════════════════════════════════════
  static Future<void> livreurRefuse(String orderId, {String? raison}) async {
    final order = await _db
        .from('orders')
        .select('buyer_id')
        .eq('id', orderId)
        .maybeSingle();
    if (order == null) return;

    if (order['buyer_id'] != null) {
      await NotificationService.commandeRefusee(
        acheteurId: order['buyer_id'] as String,
        orderId: orderId,
        raison: raison,
      );
    }
  }

  // ════════════════════════════════════════════════════════════════
  // LIVREUR MARQUE LIVRAISON TERMINÉE
  // ════════════════════════════════════════════════════════════════
  static Future<void> livraisonTerminee(String orderId) async {
    final order = await _db
        .from('orders')
        .select('buyer_id')
        .eq('id', orderId)
        .maybeSingle();
    if (order == null) return;

    if (order['buyer_id'] != null) {
      await NotificationService.livraisonLivree(
        acheteurId: order['buyer_id'] as String,
        orderId: orderId,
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
