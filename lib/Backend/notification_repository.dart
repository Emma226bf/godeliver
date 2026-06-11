import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'notification_model.dart';

class NotificationRepository {
  static final _db = Supabase.instance.client;

  // ─── Envoyer une notification (appelé côté serveur/trigger) ──
  static Future<void> envoyer({
    required String userId,
    required String titre,
    required String corps,
    required NotifType type,
    String? referenceId,
  }) async {
    await _db.from('notifications').insert({
      'user_id':      userId,
      'titre':        titre,
      'corps':        corps,
      'type':         type.name,
      'reference_id': referenceId,
      'lue':          false,
    });
  }

  // ─── Envoyer à tous les livreurs (rôle 'livreur') ─────────────
  static Future<void> envoyerTousLivreurs({
    required String titre,
    required String corps,
    required NotifType type,
    String? referenceId,
  }) async {
    try {
      // On récupère TOUS les livreurs (is_active peut être null ou false)
      final livreurs = await _db
          .from('profiles')
          .select('id')
          .eq('role', 'livreur');
      debugPrint(
        '[NotifRepo] envoyerTousLivreurs: ${livreurs.length} livreur(s) trouvé(s)',
      );
      for (final l in livreurs) {
        final uid = l['id'] as String?;
        if (uid == null) continue;
        await envoyer(
          userId: uid,
          titre: titre,
          corps: corps,
          type: type,
          referenceId: referenceId,
        );
        debugPrint('[NotifRepo] Notif envoyée à livreur $uid');
      }
    } catch (e) {
      debugPrint('[NotifRepo] Erreur envoyerTousLivreurs: $e');
    }
  }

  // ─── Écouter en temps réel les notifs d un utilisateur ───────
  static Stream<List<NotificationModel>> ecouterNotifications(String userId) {
    return _db
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(NotificationModel.fromMap).toList());
  }

  // ─── Récupérer toutes les notifs d un utilisateur ────────────
  static Future<List<NotificationModel>> fetchNotifications(String userId) async {
    final rows = await _db
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return rows.map(NotificationModel.fromMap).toList();
  }

  // ─── Marquer une notif comme lue ─────────────────────────────
  static Future<void> marquerLue(String notifId) async {
    await _db.from('notifications').update({'lue': true}).eq('id', notifId);
  }
     
  // ─── Marquer toutes les notifs comme lues ────────────────────
  static Future<void> toutMarquerLu(String userId) async {
    await _db.from('notifications')
        .update({'lue': true})
        .eq('user_id', userId)
        .eq('lue', false);
  }

  // ─── Supprimer une notification ──────────────────────────────
  static Future<void> supprimer(String notifId) async {
    await _db.from('notifications').delete().eq('id', notifId);
  }

  // ─── Compter les non lues ─────────────────────────────────────
  static Future<int> compterNonLues(String userId) async {
    final rows = await _db
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .eq('lue', false);
    return rows.length;
  }
}
      