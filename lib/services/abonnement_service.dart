import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'notification_service.dart';

class AbonnementService {
  static final _supabase = Supabase.instance.client;

  /// Vérifie si l'utilisateur courant suit déjà le vendeur
  static Future<bool> verifierSiAbonne(String vendeurId) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return false;

      final response = await _supabase
          .from('abonnements')
          .select('id')
          .eq('follower_id', user.id)
          .eq('followed_id', vendeurId)
          .maybeSingle();

      return response != null;
    } catch (e) {
      debugPrint('Erreur verifierSiAbonne: $e');
      return false;
    }
  }

  /// S'abonner à un vendeur
  static Future<void> suivreVendeur(String vendeurId, String acheteurNom) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      await _supabase.from('abonnements').insert({
        'follower_id': user.id,
        'followed_id': vendeurId,
      });

      // Notification au vendeur
      await NotificationService.messageAdmin(
        destinataireId: vendeurId,
        titre: 'Nouvel abonné 🎉',
        corps: '$acheteurNom vient de s\'abonner à votre boutique !',
      );
    } catch (e) {
      debugPrint('Erreur suivreVendeur: $e');
      rethrow;
    }
  }

  /// Se désabonner d'un vendeur
  static Future<void> nePlusSuivreVendeur(String vendeurId) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      await _supabase
          .from('abonnements')
          .delete()
          .eq('follower_id', user.id)
          .eq('followed_id', vendeurId);
    } catch (e) {
      debugPrint('Erreur nePlusSuivreVendeur: $e');
      rethrow;
    }
  }

  /// Récupérer la liste des abonnements d'un utilisateur
  static Future<List<Map<String, dynamic>>> getAbonnements() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return [];

      // On fait une jointure avec la table profiles pour récupérer les infos des vendeurs
      final response = await _supabase
          .from('abonnements')
          .select('''
            id,
            followed_id,
            created_at,
            profiles!followed_id (
              id,
              first_name,
              last_name,
              avatar_url,
              phone
            )
          ''')
          .eq('follower_id', user.id)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Erreur getAbonnements: $e');
      rethrow;
    }
  }
}
