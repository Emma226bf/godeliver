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

  // --- ADMIN : GESTION UTILISATEURS ---

  /// Récupère tous les profils avec leurs infos complètes, triés par date de création
  static Future<List<Map<String, dynamic>>> fetchUsersWithRoles() async {
    final response = await client
        .from('profiles')
        .select('*')
        .order('created_at', ascending: false);
    print('SUPABASE_DEBUG: ${response.length} utilisateurs récupérés.');
    return response;
  }

  /// Change le rôle d'un utilisateur (livreur, client_vendeur, admin)
  static Future<void> updateUserRole(String userId, String newRole) async {
    await client.from('profiles').update({'role': newRole}).eq('id', userId);
  }

  /// Active ou désactive un compte utilisateur
  static Future<void> toggleUserActive(String userId, bool isActive) async {
    await client.from('profiles').update({'is_active': isActive}).eq('id', userId);
  }

  // --- ADMIN : GESTION INVENTAIRE ---

  /// Récupère tous les produits avec les infos de la boutique associée
  static Future<List<Map<String, dynamic>>> fetchProducts() async {
    return await client
        .from('products')
        .select('*, shops(name, city)')
        .order('created_at', ascending: false);
  }

  /// Récupère l'ID de la boutique du vendeur actuel (ou en crée une par défaut)
  static Future<String> getOrCreateSellerShop() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");

    // Chercher une boutique existante
    final shops = await client.from('shops').select('id').eq('owner_id', userId);
    
    if (shops.isNotEmpty) {
      return shops[0]['id'];
    }

    // Créer une boutique par défaut si aucune n'existe
    final profile = await client.from('profiles').select('first_name, city').eq('id', userId).single();
    final newShop = await client.from('shops').insert({
      'name': 'Boutique de ${profile['first_name'] ?? 'Vendeur'}',
      'city': profile['city'] ?? 'Non spécifiée',
      'owner_id': userId,
    }).select('id').single();

    return newShop['id'];
  }

  /// Ajoute un nouveau produit dans la base
  static Future<void> addProduct(Map<String, dynamic> productData) async {
    await client.from('products').insert(productData);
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

  // --- CODE DE CONFIRMATION LIVRAISON ---

  /// Génère et stocke un code de confirmation pour une livraison acceptée
  static Future<String> genererCodeConfirmation(String livraisonId) async {
    final random = DateTime.now().millisecondsSinceEpoch;
    final code = ((random % 90000) + 10000).toString();

    await client.from('livraisons').update({
      'code_confirmation': code,
      'statut': 'en_cours',
    }).eq('id', livraisonId);

    return code;
  }

  /// Vérifie le code saisi par le livreur et termine la livraison si correct
  static Future<bool> verifierCodeConfirmation(String livraisonId, String codeSaisi) async {
    final result = await client
        .from('livraisons')
        .select('code_confirmation')
        .eq('id', livraisonId)
        .maybeSingle();

    if (result != null && result['code_confirmation'] == codeSaisi) {
      await client.from('livraisons').update({
        'statut': 'termine',
        'date_livraison': DateTime.now().toIso8601String(),
      }).eq('id', livraisonId);
      return true;
    }
    return false;
  }

  /// Récupère le code de confirmation d'une livraison (côté client)
  static Future<String?> getCodeConfirmation(String livraisonId) async {
    final result = await client
        .from('livraisons')
        .select('code_confirmation')
        .eq('id', livraisonId)
        .maybeSingle();

    return result?['code_confirmation'];
  }
}
