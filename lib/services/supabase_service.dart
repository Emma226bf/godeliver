import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

class SupabaseService {
  static final SupabaseClient client = Supabase.instance.client;

  // --- AUTHENTICATION ---

  /// Inscription d'un nouvel utilisateur avec métadonnées
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
    required String role,
  }) async {
    return await client.auth.signUp(
      email: email,
      password: password,
      data: {
        'first_name': firstName,
        'last_name': lastName,
        'phone': phone,
        'role': role,
      },
    );
  }

  /// Connexion d'un utilisateur
  static Future<AuthResponse> signIn(String email, String password) async {
    return await client.auth.signInWithPassword(email: email, password: password);
  }

  /// Déconnexion
  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  // --- PROFILES & SHOPS ---

  /// Mettre à jour le profil (ex: après inscription complète)
  static Future<void> updateProfile(Map<String, dynamic> data) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");
    await client.from('profiles').update(data).eq('id', userId);
  }

  /// Créer une boutique
  static Future<void> createShop(Map<String, dynamic> data) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");
    await client.from('shops').insert({
      ...data,
      'owner_id': userId,
    });
  }

  /// Créer un véhicule
  static Future<void> createVehicle(Map<String, dynamic> data) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");
    await client.from('vehicles').insert({
      ...data,
      'driver_id': userId,
    });
  }

  /// Récupérer le profil de l'utilisateur connecté
  static Future<Map<String, dynamic>?> getProfile() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return null;
    return await client.from('profiles').select().eq('id', userId).maybeSingle();
  }

  // --- DATABASE HELPERS ---

  static Future<List<Map<String, dynamic>>> fetchData(String tableName) async {
    return await client.from(tableName).select();
  }

  static Future<void> insertData(String tableName, Map<String, dynamic> data) async {
    await client.from(tableName).insert(data);
  }

  // --- STORAGE ---
  static Future<String> uploadImage(XFile file, String folder, String fileName) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");

    final path = '$folder/$userId/$fileName';
    final bytes = await file.readAsBytes();
    
    await client.storage.from('documents').uploadBinary(
      path, 
      bytes,
      fileOptions: const FileOptions(upsert: true),
    );

    return client.storage.from('documents').getPublicUrl(path);
  }
}
