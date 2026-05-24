import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../Backend/notification_model.dart';
import '../Backend/notification_repository.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // ─── Initialisation ──────────────────────────────────────────
  Future<void> initialiser() async {
    debugPrint('NotificationService initialisé');
  }

  // ─── Utilitaire : ID utilisateur courant ─────────────────────
  static String? get _userId =>
      Supabase.instance.client.auth.currentUser?.id;

  // ════════════════════════════════════════════════════════════════
  // ACHETEUR
  // ════════════════════════════════════════════════════════════════

  /// Notifier l acheteur que sa commande est acceptée
  static Future<void> commandeAcceptee({
    required String acheteurId,
    required String orderId,
    required String nomLivreur,
  }) async {
    await NotificationRepository.envoyer(
      userId: acheteurId,
      titre: 'Commande acceptée ✅',
      corps: '$nomLivreur a accepté votre commande et est en route.',
      type: NotifType.commandeAcceptee,
      referenceId: orderId,
    );
  }

  /// Notifier l acheteur que sa commande est refusée
  static Future<void> commandeRefusee({
    required String acheteurId,
    required String orderId,
    String? raison,
  }) async {
    await NotificationRepository.envoyer(
      userId: acheteurId,
      titre: 'Commande refusée ❌',
      corps: raison ?? 'Votre commande a été refusée par le livreur.',
      type: NotifType.commandeRefusee,
      referenceId: orderId,
    );
  }

  /// Notifier l acheteur que la livraison est en route
  static Future<void> livraisonEnRoute({
    required String acheteurId,
    required String orderId,
  }) async {
    await NotificationRepository.envoyer(
      userId: acheteurId,
      titre: 'Livreur en route 🚀',
      corps: 'Votre livreur est en chemin vers vous.',
      type: NotifType.livraisonEnRoute,
      referenceId: orderId,
    );
  }

  /// Notifier l acheteur que la livraison est arrivée
  static Future<void> livraisonLivree({
    required String acheteurId,
    required String orderId,
  }) async {
    await NotificationRepository.envoyer(
      userId: acheteurId,
      titre: 'Livraison reçue 📦',
      corps: 'Votre commande a été livrée avec succès !',
      type: NotifType.livraisonLivree,
      referenceId: orderId,
    );
  }

  // ════════════════════════════════════════════════════════════════
  // VENDEUR
  // ════════════════════════════════════════════════════════════════

  /// Notifier le vendeur d une nouvelle commande
  static Future<void> nouvelleCommande({
    required String vendeurId,
    required String orderId,
    required String nomAcheteur,
    required String montant,
  }) async {
    await NotificationRepository.envoyer(
      userId: vendeurId,
      titre: 'Nouvelle commande 🛒',
      corps: '$nomAcheteur vient de passer une commande de $montant FCFA.',
      type: NotifType.nouvelleCommande,
      referenceId: orderId,
    );
  }

  /// Notifier le vendeur que la commande est payée
  static Future<void> commandePayee({
    required String vendeurId,
    required String orderId,
    required String montant,
  }) async {
    await NotificationRepository.envoyer(
      userId: vendeurId,
      titre: 'Paiement reçu 💰',
      corps: 'Vous avez reçu un paiement de $montant FCFA.',
      type: NotifType.commandePayee,
      referenceId: orderId,
    );
  }

  // ════════════════════════════════════════════════════════════════
  // LIVREUR
  // ════════════════════════════════════════════════════════════════

  /// Notifier tous les livreurs d une nouvelle demande
  static Future<void> nouvelleDemandeLivraison({
    required String orderId,
    required String adresse,
    required String montant,
  }) async {
    await NotificationRepository.envoyerTousLivreurs(
      titre: 'Nouvelle demande 🛵',
      corps: 'Livraison disponible : $adresse — $montant FCFA',
      type: NotifType.nouvelleDemande,
      referenceId: orderId,
    );
  }

  /// Notifier le livreur que la demande a été annulée
  static Future<void> demandeAnnulee({
    required String livreurId,
    required String orderId,
  }) async {
    await NotificationRepository.envoyer(
      userId: livreurId,
      titre: 'Demande annulée ❌',
      corps: 'La demande de livraison a été annulée par l acheteur.',
      type: NotifType.demandeAnnulee,
      referenceId: orderId,
    );
  }

  // ════════════════════════════════════════════════════════════════
  // ADMIN → TOUS LES ACTEURS
  // ════════════════════════════════════════════════════════════════

  /// Admin envoie un message à un utilisateur spécifique
  static Future<void> messageAdmin({
    required String destinataireId,
    required String titre,
    required String corps,
  }) async {
    await NotificationRepository.envoyer(
      userId: destinataireId,
      titre: '📢 $titre',
      corps: corps,
      type: NotifType.messageAdmin,
    );
  }

  /// Admin envoie un message à tous les utilisateurs d un rôle
  static Future<void> messageAdminParRole({
    required String role,
    required String titre,
    required String corps,
  }) async {
    final users = await Supabase.instance.client
        .from('profiles')
        .select('id')
        .eq('role', role);
    for (final u in users) {
      await messageAdmin(
        destinataireId: u['id'] as String,
        titre: titre,
        corps: corps,
      );
    }
  }

  // ════════════════════════════════════════════════════════════════
  // LECTURE / ÉTAT
  // ════════════════════════════════════════════════════════════════

  Stream<List<NotificationModel>> ecouterMesNotifications() {
    final uid = _userId;
    if (uid == null) return const Stream.empty();
    return NotificationRepository.ecouterNotifications(uid);
  }

  Future<void> marquerLue(String notifId) =>
      NotificationRepository.marquerLue(notifId);

  Future<void> toutMarquerLu() async {
    final uid = _userId;
    if (uid != null) await NotificationRepository.toutMarquerLu(uid);
  }

  Future<void> supprimer(String notifId) =>
      NotificationRepository.supprimer(notifId);

  // Compatibilité ancien code
  Future<void> envoyerNotificationTest({
    required String titre,
    required String corps,
  }) async {
    final uid = _userId;
    if (uid == null) return;
    await NotificationRepository.envoyer(
      userId: uid,
      titre: titre,
      corps: corps,
      type: NotifType.nouveauMessage,
    );
  }
}
