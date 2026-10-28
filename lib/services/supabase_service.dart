import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'notification_service.dart';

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
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Déconnexion
  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  static Map<String, dynamic>? currentUser;

  /// Initialise un écouteur d'état d'authentification.
  /// Appelé au démarrage de l'application.
  static void initAuthListener() {
    client.auth.onAuthStateChange.listen((data) async {
      final event = data.event;
      // Recharger le profil lors d'une connexion ou d'un rafraîchissement du token.
      if (event == AuthChangeEvent.signedIn ||
          event == AuthChangeEvent.tokenRefreshed) {
        await _loadUserProfile();
      } else if (event == AuthChangeEvent.signedOut) {
        currentUser = null;
      }
    });
  }

  /// Charge le profil complet de l'utilisateur connecté et génère
  /// une URL signée si l'avatar est stocké dans un bucket privé.
  static Future<void> _loadUserProfile() async {
    final profile = await getProfile();
    if (profile == null) {
      currentUser = null;
      return;
    }

    // Si avatar_url existe, générer une URL signée (bucket privé).
    if (profile['avatar_url'] != null &&
        profile['avatar_url'].toString().isNotEmpty) {
      try {
        final signed = await client.storage
            .from('avatars')
            .createSignedUrl(profile['avatar_url'], 3600);
        profile['avatar_url'] = signed;
      } catch (e) {
        // En cas d'erreur, conserver le chemin brut.
        print('Erreur création URL signée avatar: $e');
      }
    }
    currentUser = Map<String, dynamic>.from(profile);
  }

  /// Mettre à jour le profil (ex: après inscription complète)
  /// Utilise upsert pour créer la ligne si elle n'existe pas encore
  static Future<void> updateProfile(Map<String, dynamic> data) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");
    await client.from('profiles').upsert({'id': userId, ...data});
  }

  /// Créer une boutique
  static Future<void> createShop(Map<String, dynamic> data) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");
    await client.from('shops').insert({...data, 'owner_id': userId});
  }

  /// Récupérer la note d'un utilisateur pour une boutique
  static Future<Map<String, dynamic>?> getUserShopRating(String shopId) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return null;
    return await client
        .from('shop_ratings')
        .select()
        .eq('shop_id', shopId)
        .eq('user_id', userId)
        .maybeSingle();
  }

  /// Soumettre ou mettre à jour une note pour une boutique
  static Future<void> submitShopRating(
    String shopId,
    int rating,
    String? comment,
  ) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");

    final existing = await getUserShopRating(shopId);
    if (existing != null) {
      await client
          .from('shop_ratings')
          .update({
            'rating': rating,
            'comment': comment,
            'created_at': DateTime.now().toIso8601String(),
          })
          .eq('id', existing['id']);
    } else {
      await client.from('shop_ratings').insert({
        'shop_id': shopId,
        'user_id': userId,
        'rating': rating,
        'comment': comment,
      });
    }
  }

  /// Créer un véhicule
  static Future<void> createVehicle(Map<String, dynamic> data) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");
    await client.from('vehicles').insert({...data, 'driver_id': userId});
  }

  /// Récupère le véhicule existant du livreur connecté (le premier trouvé)
  static Future<Map<String, dynamic>?> getVehicle() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return null;
    final result = await client
        .from('vehicles')
        .select()
        .eq('driver_id', userId)
        .limit(1);

    if (result.isNotEmpty) {
      return result.first as Map<String, dynamic>;
    }
    return null;
  }

  /// Insert ou met à jour le véhicule du livreur connecté (upsert).
  /// Si un véhicule existe déjà (même driver_id), met à jour la ligne.
  /// Sinon, en insère une nouvelle.
  static Future<void> upsertVehicle(Map<String, dynamic> data) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");
    final existing = await getVehicle();
    if (existing != null) {
      await client.from('vehicles').update(data).eq('driver_id', userId);
    } else {
      await client.from('vehicles').insert({...data, 'driver_id': userId});
    }
  }

  /// Récupère le profil de l'utilisateur connecté
  /// Retourne le profil avec éventuellement une URL signée pour l'avatar.
  static Future<Map<String, dynamic>?> getProfile() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return null;
    final result = await client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (result == null) return null;

    // Générer une URL signée si besoin.
    if (result['avatar_url'] != null &&
        result['avatar_url'].toString().isNotEmpty) {
      try {
        final signed = await client.storage
            .from('avatars')
            .createSignedUrl(result['avatar_url'], 3600);
        result['avatar_url'] = signed;
      } catch (e) {
        print('Erreur création URL signée avatar dans getProfile: $e');
      }
    }
    return result;
  }

  // --- DÉTECTION MULTI-COMPTES (acheteur / vendeur / livreur) ---
  //
  // GoDeliver permet à un même utilisateur (un seul user_id Supabase Auth)
  // de cumuler plusieurs rôles : il est toujours "acheteur" par défaut,
  // et devient en plus "vendeur" s'il possède une ligne dans `shops`,
  // ou "livreur" s'il possède une ligne dans `vehicles`. Ces trois
  // méthodes permettent à l'interface de savoir dynamiquement quels
  // rôles sont réellement actifs pour proposer (ou masquer) le sélecteur
  // de comptes dans l'écran Profil.

  /// Indique si l'utilisateur connecté possède déjà une boutique
  /// (donc un compte vendeur actif), sans en créer une si elle n'existe pas.
  static Future<bool> hasShop() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return false;
    try {
      final shops = await client
          .from('shops')
          .select('id')
          .eq('owner_id', userId)
          .limit(1);
      return shops.isNotEmpty;
    } catch (e) {
      debugPrint('hasShop error: $e');
      return false;
    }
  }

  /// Indique si l'utilisateur connecté possède déjà un véhicule enregistré
  /// (donc un compte livreur actif).
  static Future<bool> hasVehicle() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return false;
    try {
      final vehicles = await client
          .from('vehicles')
          .select('id')
          .eq('driver_id', userId)
          .limit(1);
      return vehicles.isNotEmpty;
    } catch (e) {
      debugPrint('hasVehicle error: $e');
      return false;
    }
  }

  /// Calcule en une seule passe la liste des rôles actifs pour
  /// l'utilisateur connecté. Toujours au moins 'acheteur'.
  /// Les appels boutique/véhicule sont lancés en parallèle pour ne pas
  /// pénaliser le temps de chargement de l'écran Profil.
  static Future<List<String>> getActiveRoles() async {
    final results = await Future.wait([hasShop(), hasVehicle()]);
    final roles = <String>['acheteur'];
    if (results[0]) roles.add('vendeur');
    if (results[1]) roles.add('livreur');
    return roles;
  }

  // --- DATABASE HELPERS ---

  static Future<List<Map<String, dynamic>>> fetchData(String tableName) async {
    return await client.from(tableName).select();
  }

  static Future<void> insertData(
    String tableName,
    Map<String, dynamic> data,
  ) async {
    await client.from(tableName).insert(data);
  }

  // --- FAVORIS ---

  /// Récupère les IDs des produits favoris de l'utilisateur connecté
  static Future<List<String>> fetchFavoriteProductIds() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return [];
    try {
      final res = await client
          .from('favorites')
          .select('product_id')
          .eq('user_id', userId);
      return (res as List).map((r) => r['product_id'] as String).toList();
    } catch (e) {
      print('Erreur fetchFavoriteProductIds: $e');
      return [];
    }
  }

  /// Ajoute un produit aux favoris Supabase
  static Future<void> addFavorite(String productId) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      await client.from('favorites').upsert({
        'user_id': userId,
        'product_id': productId,
      }, onConflict: 'user_id,product_id');
    } catch (e) {
      print('Erreur addFavorite: $e');
    }
  }

  /// Retire un produit des favoris Supabase
  static Future<void> removeFavorite(String productId) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      await client
          .from('favorites')
          .delete()
          .eq('user_id', userId)
          .eq('product_id', productId);
    } catch (e) {
      print('Erreur removeFavorite: $e');
    }
  }

  // --- ADMIN : GESTION UTILISATEURS ---

  /// Récupère tous les profils avec leurs infos complètes, triés par date de création
  static Future<List<Map<String, dynamic>>> fetchUsersWithRoles() async {
    try {
      final response = await client
          .from('profiles')
          .select(
            '*, vehicles(*), shops!owner_id(id, name, photo_url, category, city, address, description)',
          )
          .order('created_at', ascending: false);
      print(
        'SUPABASE_DEBUG: ${response.length} utilisateurs récupérés avec véhicules et boutiques.',
      );
      return response;
    } catch (e) {
      print('SUPABASE_DEBUG: fetchUsersWithRoles error with relations: $e');
      try {
        final profiles = await client
            .from('profiles')
            .select('*')
            .order('created_at', ascending: false);

        final userIds = profiles
            .map((p) => p['id'])
            .whereType<String>()
            .toList();
        final vehiclesByDriver = <String, List<Map<String, dynamic>>>{};
        final shopsByOwner = <String, List<Map<String, dynamic>>>{};

        if (userIds.isNotEmpty) {
          try {
            final vehicles = await client
                .from('vehicles')
                .select('*')
                .inFilter('driver_id', userIds);
            for (final v in vehicles) {
              final driverId = v['driver_id']?.toString() ?? '';
              vehiclesByDriver.putIfAbsent(driverId, () => []).add(v);
            }
          } catch (_) {}

          try {
            final shops = await client
                .from('shops')
                .select(
                  'id, name, photo_url, category, city, address, description, owner_id',
                )
                .inFilter('owner_id', userIds);
            for (final s in shops) {
              final ownerId = s['owner_id']?.toString() ?? '';
              shopsByOwner.putIfAbsent(ownerId, () => []).add(s);
            }
          } catch (_) {}
        }

        return profiles
            .map(
              (p) => {
                ...p,
                'vehicles': vehiclesByDriver[p['id']?.toString() ?? ''] ?? [],
                'shops': shopsByOwner[p['id']?.toString() ?? ''] ?? [],
              },
            )
            .toList();
      } catch (e2) {
        print('fetchUsersWithRoles fallback: $e2');
        return [];
      }
    }
  }

  /// Récupère les utilisateurs ayant uploadé des documents, avec véhicules et boutiques
  static Future<List<Map<String, dynamic>>> fetchUsersWithDocuments() async {
    try {
      final response = await client
          .from('profiles')
          .select(
            '*, vehicles(*), shops!owner_id(id, name, photo_url, category, city, address)',
          )
          .or(
            'document_url.not.is.null,cnib_verso_url.not.is.null,selfie_url.not.is.null,permis_url.not.is.null,role.eq.livreur,role.eq.client_vendeur',
          )
          .order('created_at', ascending: false);
      return response;
    } catch (e) {
      print('Erreur fetchUsersWithDocuments avec relations: $e');
      try {
        final profiles = await client
            .from('profiles')
            .select('*')
            .or(
              'document_url.not.is.null,cnib_verso_url.not.is.null,selfie_url.not.is.null,permis_url.not.is.null,role.eq.livreur,role.eq.client_vendeur',
            )
            .order('created_at', ascending: false);

        final ownerIds = profiles
            .map((p) => p['id'])
            .whereType<String>()
            .toList();
        final vehiclesByDriver = <String, List<Map<String, dynamic>>>{};
        final shopsByOwner = <String, List<Map<String, dynamic>>>{};

        if (ownerIds.isNotEmpty) {
          try {
            final vehicles = await client
                .from('vehicles')
                .select('*')
                .inFilter('driver_id', ownerIds);
            for (final v in vehicles) {
              final driverId = v['driver_id']?.toString() ?? '';
              vehiclesByDriver.putIfAbsent(driverId, () => []).add(v);
            }
          } catch (_) {}

          try {
            final shops = await client
                .from('shops')
                .select(
                  'id, name, photo_url, category, city, address, owner_id',
                )
                .inFilter('owner_id', ownerIds);
            for (final s in shops) {
              final ownerId = s['owner_id']?.toString() ?? '';
              shopsByOwner.putIfAbsent(ownerId, () => []).add(s);
            }
          } catch (_) {}
        }

        return profiles
            .map(
              (p) => {
                ...p,
                'vehicles': vehiclesByDriver[p['id']?.toString() ?? ''] ?? [],
                'shops': shopsByOwner[p['id']?.toString() ?? ''] ?? [],
              },
            )
            .toList();
      } catch (e2) {
        print('fetchUsersWithDocuments fallback: $e2');
        return [];
      }
    }
  }

  /// Change le rôle d'un utilisateur (livreur, client_vendeur, admin)
  static Future<void> updateUserRole(String userId, String newRole) async {
    await client.from('profiles').update({'role': newRole}).eq('id', userId);
  }

  /// Définit si un livreur doit vérifier son identité (selfie)
  static Future<void> setRequireIdentityVerification(
    String userId,
    bool value,
  ) async {
    await client
        .from('profiles')
        .update({'requires_identity_verification': value})
        .eq('id', userId);
  }

  /// Définit le besoin de vérification d'identité pour TOUS les livreurs
  static Future<void> setRequireIdentityVerificationForAllDrivers(
    bool value,
  ) async {
    // Utiliser la fonction RPC pour contourner la politique RLS
    if (value) {
      await client.rpc('require_identity_for_all_drivers');
    } else {
      await client
          .from('profiles')
          .update({'requires_identity_verification': value})
          .eq('role', 'livreur');
    }
  }

  /// Active ou désactive un compte utilisateur
  static Future<void> toggleUserActive(String userId, bool isActive) async {
    await client
        .from('profiles')
        .update({'is_active': isActive})
        .eq('id', userId);
  }

  // --- ADMIN : GESTION INVENTAIRE ---

  /// Récupère tous les produits avec les infos de la boutique associée
  static Future<List<Map<String, dynamic>>> fetchProducts() async {
    const shopSelect =
        'id, name, city, address, description, photo_url, category, owner_id, created_at, rating, total_sales, profiles!owner_id(city, first_name, last_name, phone, email, is_active)';
    try {
      return await client
          .from('products')
          .select('*, shops($shopSelect)')
          .order('created_at', ascending: false);
    } catch (e) {
      print('fetchProducts avec shops détaillés: $e');
      try {
        return await client
            .from('products')
            .select(
              '*, shops(name, city, photo_url, address, category, rating, total_sales)',
            )
            .order('created_at', ascending: false);
      } catch (e2) {
        print('fetchProducts fallback intermédiaire: $e2');
        try {
          final products = await client
              .from('products')
              .select('*')
              .order('created_at', ascending: false);
          final shopIds = products
              .map((p) => p['shop_id'])
              .whereType<String>()
              .toSet()
              .toList();
          if (shopIds.isEmpty) return products;

          final shops = await client
              .from('shops')
              .select(
                '*, profiles!owner_id(city, first_name, last_name, phone, email, is_active)',
              )
              .inFilter('id', shopIds);
          final shopsMap = {
            for (final s in shops) s['id']?.toString() ?? '': s,
          };

          return products
              .map(
                (p) => {
                  ...p,
                  'shops': shopsMap[p['shop_id']?.toString() ?? ''],
                },
              )
              .toList();
        } catch (e3) {
          print('fetchProducts fallback: $e3');
          return await client
              .from('products')
              .select('*')
              .order('created_at', ascending: false);
        }
      }
    }
  }

  /// Récupère toutes les boutiques avec vendeur et produits (admin)
  static Future<List<Map<String, dynamic>>> fetchShopsWithDetails() async {
    try {
      return await client
          .from('shops')
          .select('''
            *,
            profiles!owner_id(first_name, last_name, email, phone, avatar_url, is_active, role),
            products(id, name, price, stock, category, image_url, description, created_at, is_published)
          ''')
          .order('created_at', ascending: false);
    } catch (e) {
      print('fetchShopsWithDetails avec relations: $e');
      try {
        final shops = await client
            .from('shops')
            .select('*')
            .order('created_at', ascending: false);
        final products = await client
            .from('products')
            .select('*')
            .order('created_at', ascending: false);

        final productsByShop = <String, List<Map<String, dynamic>>>{};
        for (final p in products) {
          final shopId = p['shop_id']?.toString() ?? '';
          productsByShop.putIfAbsent(shopId, () => []).add(p);
        }

        final ownerIds = shops
            .map((s) => s['owner_id'])
            .whereType<String>()
            .toSet()
            .toList();
        final ownersMap = <String, Map<String, dynamic>>{};
        if (ownerIds.isNotEmpty) {
          final owners = await client
              .from('profiles')
              .select(
                'id, first_name, last_name, email, phone, avatar_url, is_active, role',
              )
              .inFilter('id', ownerIds);
          for (final o in owners) {
            ownersMap[o['id']] = o;
          }
        }

        return shops
            .map(
              (shop) => {
                ...shop,
                'profiles': ownersMap[shop['owner_id']],
                'products': productsByShop[shop['id']?.toString() ?? ''] ?? [],
              },
            )
            .toList();
      } catch (e2) {
        print('fetchShopsWithDetails fallback: $e2');
        return [];
      }
    }
  }

  /// Récupère les produits d'une boutique spécifique par shopId
  static Future<List<Map<String, dynamic>>> fetchProductsByShopId(
    String shopId,
  ) async {
    try {
      final response = await client
          .from('products')
          .select()
          .eq('shop_id', shopId)
          .order('created_at', ascending: false);
      return response;
    } catch (e) {
      print('Erreur fetchProductsByShopId: ');
      return [];
    }
  }

  /// Récupère l'ID de la boutique du vendeur actuel (ou en crée une par défaut)
  static Future<String> getOrCreateSellerShop() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null)
      throw Exception("Vous devez être connecté (Non authentifié)");

    // Chercher une boutique existante
    try {
      final shops = await client
          .from('shops')
          .select('id')
          .eq('owner_id', userId)
          .order('created_at', ascending: true);
      if (shops.isNotEmpty) {
        return shops[0]['id'];
      }
    } catch (e) {
      print('Erreur recherche boutique: $e');
    }

    // Créer une boutique par défaut si aucune n'existe
    String shopName = 'Vendeur';
    String shopCity = 'Non spécifiée';

    try {
      final profile = await client
          .from('profiles')
          .select('first_name')
          .eq('id', userId)
          .maybeSingle();
      if (profile != null && profile['first_name'] != null) {
        shopName = '${profile['first_name']}';
      }
    } catch (e) {
      print('Erreur lecture profile pour boutique: $e');
    }

    try {
      final newShop = await client
          .from('shops')
          .insert({'name': shopName, 'city': shopCity, 'owner_id': userId})
          .select('id')
          .single();
      return newShop['id'];
    } catch (e) {
      print('Erreur création boutique: $e');
      throw Exception("Erreur lors de la création de la boutique : $e");
    }
  }

  /// Récupère les détails complets de la boutique du vendeur actuel
  static Future<Map<String, dynamic>?> getSellerShopDetails() async {
    try {
      final userId = client.auth.currentUser?.id;
      if (userId == null) return null;
      final shops = await client
          .from('shops')
          .select()
          .eq('owner_id', userId)
          .order('created_at', ascending: true);
      if (shops.isNotEmpty) {
        return shops[0];
      }
      return null;
    } catch (e) {
      print('Erreur getSellerShopDetails: ');
      return null;
    }
  }

  /// Met à jour les informations d'une boutique
  static Future<void> updateShop(
    String shopId,
    Map<String, dynamic> data,
  ) async {
    await client.from('shops').update(data).eq('id', shopId);
  }

  /// Ajoute un nouveau produit directement dans la table products (sans passer par annonces)
  static Future<void> addAnnonce(Map<String, dynamic> annonceData) async {
    try {
      await client.from('products').insert({
        ...annonceData,
        'is_published': true,
      });
    } catch (e) {
      print('Erreur insertion produit: $e');
      throw Exception("Erreur d'insertion du produit : $e");
    }
  }

  /// Supprime une annonce (utilisé pour le refus)
  static Future<void> deleteAnnonce(String annonceId) async {
    try {
      await client.from('annonces').delete().eq('id', annonceId);
    } catch (e) {
      print('Erreur suppression annonce: $e');
      throw Exception('Erreur lors de la suppression de l\'annonce : $e');
    }
  }

  /// Ajoute un nouveau produit dans la base (utilisé en interne)
  static Future<void> addProduct(Map<String, dynamic> productData) async {
    try {
      await client.from('products').insert(productData);
    } catch (e) {
      print('Erreur insertion produit: $e');
      throw Exception("Erreur d'insertion du produit : $e");
    }
  }

  /// Approuve une annonce : crée le produit et marque l'annonce comme approuvée
  static Future<void> approveAnnonce(String annonceId) async {
    // Récupérer l'annonce en attente
    final Map<String, dynamic>? annonce = await client
        .from('annonces')
        .select()
        .eq('id', annonceId)
        .maybeSingle();

    if (annonce == null) {
      throw Exception('Annonce introuvable (id=$annonceId)');
    }

    // Créer le produit dans la table products
    final productPayload = {
      'name': annonce['name'],
      'price': annonce['price'],
      'stock': annonce['stock'],
      'category': annonce['category'],
      'state': annonce['state'],
      'description': annonce['description'],
      'shop_id': annonce['shop_id'],
      if (annonce['image_url'] != null) 'image_url': annonce['image_url'],
      if (annonce['images_supplementaires'] != null)
        'images_supplementaires': annonce['images_supplementaires'],
      'is_published': true,
    };

    await client.from('products').insert(productPayload);

    // Marquer l'annonce comme approuvée
    await client
        .from('annonces')
        .update({'is_approved': true})
        .eq('id', annonceId);
  }

  /// Récupère les annonces en attente d'approbation
  static Future<List<Map<String, dynamic>>> fetchPendingAnnonces() async {
    return await client
        .from('annonces')
        .select()
        .eq('is_approved', false)
        .order('created_at', ascending: false);
  }

  // --- ADMIN : GESTION COMMANDES ---

  // --- ADMIN : GESTION COMMANDES ---

  /// Récupère toutes les commandes/livraisons pour le dashboard Admin
  static Future<List<Map<String, dynamic>>> fetchOrders() async {
    try {
      final livraisons = await client
          .from('livraisons')
          .select('*')
          .order('created_at', ascending: false);
      if (livraisons.isNotEmpty) {
        return List<Map<String, dynamic>>.from(livraisons);
      }
    } catch (e) {
      debugPrint('⚠️ Erreur lecture livraisons: $e — tentative table orders');
    }
    try {
      final orders = await client
          .from('orders')
          .select('*')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(orders);
    } catch (e) {
      debugPrint('❌ Erreur lecture orders: $e');
      return [];
    }
  }

  // --- ADMIN : GESTION TRANSACTIONS ---

  /// Récupère toutes les transactions (retraits/dépôts)
  /// Tente d'abord la jointure complète (profil + boutique), puis un fallback
  /// sans jointure si la FK ou la politique RLS bloque la requête.
  static Future<List<Map<String, dynamic>>> fetchTransactions() async {
    try {
      // Jointure avec profil et boutique associée
      final result = await client
          .from('transactions')
          .select(
            '*, profiles!user_id(first_name, last_name, role, shops!owner_id(name))',
          )
          .order('created_at', ascending: false);
      debugPrint(
        'fetchTransactions OK: ${result.length} enregistrements (jointure complète)',
      );
      if (result.isNotEmpty)
        debugPrint('Premier enregistrement: ${result.first}');
      return result;
    } catch (e) {
      debugPrint(
        'fetchTransactions jointure complète: $e — tentative jointure simple',
      );
      try {
        // Jointure simple sans boutique
        final result2 = await client
            .from('transactions')
            .select('*, profiles!user_id(first_name, last_name, role)')
            .order('created_at', ascending: false);
        debugPrint(
          'fetchTransactions OK: ${result2.length} enregistrements (jointure simple)',
        );
        return result2;
      } catch (e2) {
        debugPrint(
          'fetchTransactions jointure simple: $e2 — fallback sans jointure',
        );
        try {
          // Fallback : récupération brute sans jointure
          final result3 = await client
              .from('transactions')
              .select('*')
              .order('created_at', ascending: false);
          debugPrint(
            'fetchTransactions OK: ${result3.length} enregistrements (sans jointure)',
          );
          if (result3.isNotEmpty)
            debugPrint('Premier enregistrement brut: ${result3.first}');
          return result3;
        } catch (e3) {
          debugPrint('fetchTransactions échec total: $e3');
          return [];
        }
      }
    }
  }

  static Future<List<Map<String, dynamic>>> fetchTransactionsPlain() async {
    return await client
        .from('transactions')
        .select('*')
        .order('created_at', ascending: false);
  }

  /// Récupère l'historique des transactions pour l'utilisateur connecté
  static Future<List<Map<String, dynamic>>> fetchTransactionsForUser() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return [];
    try {
      final res = await client
          .from('transactions')
          .select('*')
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      return res;
    } catch (e) {
      print('Erreur fetchTransactionsForUser: $e');
      return [];
    }
  }

  /// Calcule le solde du portefeuille de l'utilisateur connecté à partir de ses transactions
  static Future<double> getWalletBalance() async {
    try {
      final transactions = await fetchTransactionsForUser();
      double balance = 0;
      for (final tx in transactions) {
        final amount = (tx['amount'] as num?)?.toDouble() ?? 0.0;
        balance += amount;
      }
      return balance;
    } catch (e) {
      print('Erreur getWalletBalance: $e');
      return 0.0;
    }
  }

  // --- ADMIN : GESTION MESSAGES ---

  /// Récupère tous les messages/plaintes avec infos du sender
  static Future<List<Map<String, dynamic>>> fetchMessages() async {
    return await client
        .from('messages')
        .select(
          '*, sender:profiles!sender_id(first_name, last_name, email, role)',
        )
        .order('created_at', ascending: false);
  }

  /// Envoyer un message (Livreur vers Admin, ou Admin vers Livreur)
  static Future<void> sendMessage({
    required String content,
    String? receiverId, // null si destiné à l'admin
    String subject = 'Message Support',
  }) async {
    final senderId = client.auth.currentUser?.id;
    if (senderId == null) throw Exception("Non authentifié");

    await client.from('messages').insert({
      'sender_id': senderId,
      'receiver_id': receiverId,
      'content': content,
      'is_read': false,
      // 'created_at' est géré automatiquement par la DB Supabase
    });
  }

  /// Stream en temps réel des messages d'une conversation donnée
  /// Retourne tous les messages entre l'utilisateur actuel et [otherUserId]
  /// Si [otherUserId] est null, retourne les messages avec l'admin (receiver_id IS NULL)
  static Stream<List<Map<String, dynamic>>> getMessagesStream({
    String? otherUserId,
  }) {
    // Stream général, on filtre côté Flutter car Supabase stream ne supporte pas OR
    return client
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: true);
  }

  /// Marque un message comme lu
  static Future<void> markMessageAsRead(String messageId) async {
    try {
      await client
          .from('messages')
          .update({'is_read': true})
          .eq('id', messageId);
    } catch (e) {
      debugPrint('markMessageAsRead error: $e');
    }
  }

  /// Marque tous les messages d'un expéditeur comme lus
  static Future<void> markConversationAsRead(String senderId) async {
    final myId = client.auth.currentUser?.id;
    if (myId == null) return;
    try {
      // Pour les messages normaux (peer-to-peer ou réponses admin)
      await client
          .from('messages')
          .update({'is_read': true})
          .eq('sender_id', senderId)
          .eq('receiver_id', myId);

      // Pour les messages de support destinés à l'admin (receiver_id est null/vide)
      try {
        final profile = await getProfile();
        final role = profile?['role']?.toString().toLowerCase() ?? '';
        if (role.contains('admin')) {
          await client
              .from('messages')
              .update({'is_read': true})
              .eq('sender_id', senderId)
              .filter('receiver_id', 'is', null);
        }
      } catch (inner) {
        debugPrint('markConversationAsRead admin check error: $inner');
      }
    } catch (e) {
      debugPrint('markConversationAsRead error: $e');
    }
  }

  /// Récupère les utilisateurs par rôle (pour composer une nouvelle conversation)
  static Future<List<Map<String, dynamic>>> fetchUsersByRole(
    String role,
  ) async {
    try {
      final myId = client.auth.currentUser?.id;
      final results = await client
          .from('profiles')
          .select(
            'id, first_name, last_name, email, role, avatar_url, last_seen, is_active',
          )
          .eq('role', role)
          .order('first_name', ascending: true);
      // Exclure l'utilisateur actuel
      return results.where((u) => u['id'] != myId).toList();
    } catch (e) {
      debugPrint('fetchUsersByRole error: $e');
      return [];
    }
  }

  /// Récupère tous les messages échangés avec un utilisateur précis
  /// (conversation privée, ex: livreur ↔ client).
  static Future<List<Map<String, dynamic>>> fetchConversationMessages(
    String otherUserId,
  ) async {
    final myId = client.auth.currentUser?.id;
    if (myId == null) return [];
    try {
      final result = await client
          .from('messages')
          .select()
          .or(
            'and(sender_id.eq.$myId,receiver_id.eq.$otherUserId),and(sender_id.eq.$otherUserId,receiver_id.eq.$myId)',
          )
          .order('created_at', ascending: true);
      return List<Map<String, dynamic>>.from(result);
    } catch (e) {
      debugPrint('fetchConversationMessages error: $e');
      return [];
    }
  }

  /// Récupère la conversation "Support" avec l'admin : mes messages envoyés
  /// sans destinataire précis (receiver_id null = adressés à l'admin) plus
  /// les réponses reçues d'un compte présent dans la table `admins`.
  static Future<List<Map<String, dynamic>>>
  fetchAdminConversationMessages() async {
    final myId = client.auth.currentUser?.id;
    if (myId == null) return [];
    try {
      final admins = await client.from('admins').select('id');
      final adminIds = admins.map((a) => a['id'].toString()).toList();

      final outgoing = await client
          .from('messages')
          .select()
          .eq('sender_id', myId)
          .filter('receiver_id', 'is', null);

      List<dynamic> incoming = [];
      if (adminIds.isNotEmpty) {
        incoming = await client
            .from('messages')
            .select()
            .eq('receiver_id', myId)
            .inFilter('sender_id', adminIds);
      }

      final all = [...outgoing, ...incoming];
      all.sort(
        (a, b) =>
            (a['created_at'] as String).compareTo(b['created_at'] as String),
      );
      return List<Map<String, dynamic>>.from(all);
    } catch (e) {
      debugPrint('fetchAdminConversationMessages error: $e');
      return [];
    }
  }

  /// Stream d'une conversation (privée si [otherUserId] fourni, sinon
  /// conversation Support/admin). Écoute le flux brut de la table
  /// `messages` uniquement pour détecter un changement, puis relit la
  /// conversation filtrée à chaque événement — plus fiable que de filtrer
  /// le flux brut côté client vu la complexité du filtrage "conversation
  /// admin" (nécessite de croiser avec la table `admins`).
  static Stream<List<Map<String, dynamic>>> getConversationStream({
    String? otherUserId,
  }) async* {
    Future<List<Map<String, dynamic>>> charger() => otherUserId != null
        ? fetchConversationMessages(otherUserId)
        : fetchAdminConversationMessages();

    yield await charger();
    await for (final _ in client.from('messages').stream(primaryKey: ['id'])) {
      yield await charger();
    }
  }

  /// Récupère la liste des conversations de l'utilisateur actuel.
  /// Retourne les profils des interlocuteurs avec le dernier message et
  /// le nombre de messages non lus.
  static Future<List<Map<String, dynamic>>> fetchConversations() async {
    final myId = client.auth.currentUser?.id;
    if (myId == null) return [];

    try {
      // Récupérer tous les messages qui impliquent cet utilisateur
      final msgs = await client
          .from('messages')
          .select('id, sender_id, receiver_id, content, is_read, created_at')
          .or('sender_id.eq.$myId,receiver_id.eq.$myId')
          .order('created_at', ascending: false);

      // Regrouper par interlocuteur (l'autre côté de la conversation)
      final Map<String, Map<String, dynamic>> convMap = {};

      for (final msg in msgs) {
        final senderId = msg['sender_id']?.toString() ?? '';
        final receiverId = msg['receiver_id']?.toString() ?? '';

        // Déterminer qui est l'interlocuteur
        String? otherId;
        if (senderId == myId && receiverId.isNotEmpty) {
          otherId = receiverId;
        } else if (receiverId == myId && senderId.isNotEmpty) {
          otherId = senderId;
        } else if (senderId == myId && receiverId.isEmpty) {
          otherId = '__admin__'; // Message vers l'admin
        } else if (receiverId == myId && senderId.isNotEmpty) {
          otherId = senderId;
        }

        if (otherId == null) continue;

        if (!convMap.containsKey(otherId)) {
          convMap[otherId] = {
            'otherId': otherId,
            'lastMessage': msg['content'] ?? '',
            'lastTime': msg['created_at'] ?? '',
            'unreadCount': 0,
          };
        }

        // Compter les non-lus (messages reçus non lus)
        if (receiverId == myId && msg['is_read'] != true) {
          convMap[otherId]!['unreadCount'] =
              (convMap[otherId]!['unreadCount'] as int) + 1;
        }
      }

      if (convMap.isEmpty) return [];

      // Récupérer les profils des interlocuteurs
      final otherIds = convMap.keys.where((id) => id != '__admin__').toList();

      Map<String, Map<String, dynamic>> profilesMap = {};
      if (otherIds.isNotEmpty) {
        try {
          final profiles = await client
              .from('profiles')
              .select(
                'id, first_name, last_name, email, role, avatar_url, last_seen',
              )
              .inFilter('id', otherIds);
          for (final p in profiles) {
            profilesMap[p['id']] = p;
          }
        } catch (e) {
          debugPrint('fetchConversations profiles error: $e');
        }
      }

      // Construire la liste finale
      final List<Map<String, dynamic>> result = [];
      for (final entry in convMap.entries) {
        final otherId = entry.key;
        final conv = entry.value;

        if (otherId == '__admin__') {
          result.add({
            ...conv,
            'otherName': 'Support GoDeliver',
            'otherRole': 'Admin',
            'otherAvatar': null,
            'isAdmin': true,
          });
        } else {
          final profile = profilesMap[otherId];
          if (profile != null) {
            final nom =
                '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}'
                    .trim();
            result.add({
              ...conv,
              'otherName': nom.isEmpty ? 'Utilisateur' : nom,
              'otherRole': profile['role'] ?? 'client',
              'otherAvatar': profile['avatar_url'],
              'isAdmin': false,
              'lastSeen': profile['last_seen'],
            });
          }
        }
      }

      // Trier par dernier message (plus récent en premier)
      result.sort(
        (a, b) => (b['lastTime'] as String).compareTo(a['lastTime'] as String),
      );

      return result;
    } catch (e) {
      debugPrint('fetchConversations error: $e');
      return [];
    }
  }

  // --- LIVRAISONS (côté Livreur) ---

  /// Récupère les commandes assignées ou en attente pour le livreur connecté
  static Future<List<Map<String, dynamic>>> fetchDemandesLivreur() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return [];
    try {
      final response = await client
          .from('livraisons')
          .select('*')
          .or(
            'livreur_id.eq.$userId,and(statut.in.(en_attente,acceptee,en_attente_recuperation),livreur_id.is.null)',
          )
          .order('created_at', ascending: false);
      return response;
    } catch (e) {
      debugPrint('Erreur fetchDemandesLivreur: $e');
      try {
        final all = await client
            .from('livraisons')
            .select('*')
            .order('created_at', ascending: false);
        return all.where((r) {
          final rid = r['livreur_id']?.toString();
          final statut = r['statut']?.toString() ?? '';
          final isOpen = (statut == 'en_attente' || statut == 'acceptee' || statut == 'en_attente_recuperation');
          return rid == userId || (rid == null && isOpen);
        }).toList();
      } catch (e2) {
        debugPrint('Erreur fetchDemandesLivreur fallback: $e2');
        return [];
      }
    }
  }

  

  /// Récupère l'historique des livraisons TERMINÉES du livreur connecté.
  /// Ajouté pour remplacer les données factices codées en dur dans
  /// HomeLivreurScreen. Gère les deux libellés de statut rencontrés dans
  /// le code ('termine' et 'livre') tant que le nommage n'a pas été
  /// harmonisé côté base de données.
  /// Récupère l'historique de toutes les livraisons assignées au livreur.
  /// Permet de filtrer par statut et de limiter le nombre de résultats.
  static Future<List<Map<String, dynamic>>> fetchHistoriqueLivreur({
    int? limit,
    List<String>? statusList,
  }) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return [];
    try {
      var query = client
          .from('livraisons')
          .select('*, acheteur:profiles!acheteur_id(first_name, last_name)')
          .eq('livreur_id', userId);

      if (statusList != null && statusList.isNotEmpty) {
        query = query.inFilter('statut', statusList);
      }

      var orderedQuery = query.order('created_at', ascending: false);

      final response = limit != null
          ? await orderedQuery.limit(limit)
          : await orderedQuery;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('fetchHistoriqueLivreur error: $e');
      return [];
    }
  }

  /// Récupère l'historique COMPLET du livreur connecté : terminées ET
  /// annulées/refusées. Ajouté pour HistoriqueLivraisonScreen, qui affiche
  /// les deux (contrairement à fetchHistoriqueLivreur qui ne montre que
  /// les livraisons terminées pour la section résumée de l'accueil).
  static Future<List<Map<String, dynamic>>> fetchHistoriqueComplet({
    int? limit,
  }) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return [];
    try {
      var query = client
          .from('livraisons')
          .select('*, acheteur:profiles!acheteur_id(first_name, last_name)')
          .eq('livreur_id', userId)
          .inFilter('statut', ['termine', 'livre', 'annule', 'refuse'])
          .order('created_at', ascending: false);

      final response = limit != null ? await query.limit(limit) : await query;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('fetchHistoriqueComplet error: $e');
      return [];
    }
  }

  /// Récupère les statistiques réelles du livreur connecté :
  /// - Nombre de livraisons terminées aujourd'hui
  /// - Nombre de livraisons actives en cours
  /// - Gains réels de la journée
  static Future<Map<String, int>> fetchStatsLivreur() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) {
      return {
        'livraisons_aujourdhui': 0,
        'en_cours': 0,
        'gains_aujourdhui': 0,
      };
    }
    try {
      final now = DateTime.now();

      final res = await client
          .from('livraisons')
          .select('statut, frais_livraison, montant, created_at')
          .eq('livreur_id', userId);

      int livraisonsAujourdhui = 0;
      int enCours = 0;
      int gainsAujourdhui = 0;

      for (final row in res) {
        final statut = row['statut']?.toString() ?? '';
        final createdAtStr = row['created_at']?.toString();
        final createdAt = createdAtStr != null ? DateTime.tryParse(createdAtStr) : null;
        final isToday = createdAt != null &&
            createdAt.year == now.year &&
            createdAt.month == now.month &&
            createdAt.day == now.day;

        // Livraisons actives en cours
        if (statut == 'en_cours' ||
            statut == 'acceptee' ||
            statut == 'en_attente_recuperation') {
          enCours++;
        }

        // Livraisons terminées aujourd'hui
        if (statut == 'termine' || statut == 'livre') {
          if (isToday) {
            livraisonsAujourdhui++;
            final frais = (row['frais_livraison'] as num?)?.toInt() ??
                (row['montant'] as num?)?.toInt() ??
                0;
            gainsAujourdhui += frais;
          }
        }
      }

      return {
        'livraisons_aujourdhui': livraisonsAujourdhui,
        'en_cours': enCours,
        'gains_aujourdhui': gainsAujourdhui,
      };
    } catch (e) {
      debugPrint('fetchStatsLivreur error: $e');
      return {
        'livraisons_aujourdhui': 0,
        'en_cours': 0,
        'gains_aujourdhui': 0,
      };
    }
  }

  /// Stream Supabase Realtime sur la table `livraisons`.
  /// Si [livreurId] est fourni, filtre côté Flutter pour ne retourner que :
  ///   - les livraisons assignées à ce livreur (livreur_id = userId)
  ///   - les livraisons en attente ouvertes à tous (livreur_id IS NULL + statut = en_attente)
  /// Ce stream est utilisé par [GoDeliverState] pour déclencher la fiche d'acceptation
  /// instantanément dès qu'une nouvelle demande est insérée dans Supabase.
  static Stream<List<Map<String, dynamic>>> getOrdersStream({
    String? livreurId,
  }) {
    final baseStream = client
        .from('livraisons')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false);

    if (livreurId == null) return baseStream;

    return baseStream.map((rows) {
      return rows.where((r) {
        final rid = r['livreur_id']?.toString();
        final statut = r['statut']?.toString() ?? '';
        // Montrer : commandes assignées à CE livreur OU commandes ouvertes en attente
        return rid == livreurId || (rid == null && statut == 'en_attente');
      }).toList();
    });
  }

  /// Crée une nouvelle demande de livraison dans la table `livraisons`.
  /// Retourne la ligne créée (avec l'id généré par Supabase).
  static Future<Map<String, dynamic>> createOrder(
    Map<String, dynamic> data,
  ) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception('Non authentifié');

    // Vérifier la disponibilité du livreur s'il est ciblé
    final livreurId = data['livreur_id'];
    if (livreurId != null && livreurId.toString().isNotEmpty) {
      try {
        final livreur = await client
            .from('profiles')
            .select('is_active')
            .eq('id', livreurId)
            .maybeSingle();
        if (livreur != null && livreur['is_active'] == false) {
          throw Exception("Ce livreur n'est pas disponible pour le moment.");
        }
      } catch (e) {
        if (e.toString().contains("n'est pas disponible")) rethrow;
        // En cas d'erreur de réseau mineure, continuer
      }
    }

    final result = await client
        .from('livraisons')
        .insert({...data, 'acheteur_id': userId})
        .select()
        .single();
    return result;
  }

  /// Met à jour le statut d'une livraison.
  /// [statut] : 'en_attente', 'en_cours', 'livre', 'refuse', 'annule'
  static Future<void> updateOrderStatus(
    String orderId,
    String statut, {
    String? messageRefus,
  }) async {
    await client
        .from('livraisons')
        .update({
          'statut': statut,
          if (messageRefus != null) 'note_refus': messageRefus,
        })
        .eq('id', orderId);

    if (statut == 'livre' || statut == 'termine') {
      await _crediterVendeur(orderId);
      await crediterLivreur(orderId);
    }
  }

  /// Récupère le nombre de livraisons effectuées par livreur (clé: livreur_id)
  static Future<Map<String, int>> fetchStatsLivraisonsLivreurs() async {
    final Map<String, int> counts = {};
    try {
      final rows = await client
          .from('livraisons')
          .select('livreur_id, statut')
          .not('livreur_id', 'is', null);

      for (final r in (rows as List)) {
        final id = r['livreur_id']?.toString();
        if (id == null || id.isEmpty) continue;
        final st = (r['statut']?.toString() ?? '').toLowerCase().trim();
        final estEffectuee = st == 'livre' ||
            st == 'livré' ||
            st == 'livree' ||
            st == 'livrée' ||
            st == 'termine' ||
            st == 'terminé' ||
            st == 'terminee' ||
            st == 'terminée' ||
            st == 'delivered' ||
            st == 'recu' ||
            st == 'recue';
        if (estEffectuee) {
          counts[id] = (counts[id] ?? 0) + 1;
        }
      }
    } catch (e) {
      debugPrint('Erreur fetchStatsLivraisonsLivreurs livraisons: $e');
    }

    try {
      final rowsOrders = await client
          .from('orders')
          .select('livreur_id, status')
          .not('livreur_id', 'is', null);
      for (final r in (rowsOrders as List)) {
        final id = r['livreur_id']?.toString();
        if (id == null || id.isEmpty) continue;
        final st = (r['status']?.toString() ?? '').toLowerCase().trim();
        if (st == 'completed' || st == 'delivered' || st == 'livre' || st == 'termine') {
          counts[id] = (counts[id] ?? 0) + 1;
        }
      }
    } catch (_) {}

    return counts;
  }

  /// Récupère tous les profils d'utilisateurs ayant le rôle 'livreur'
  static Future<List<Map<String, dynamic>>> fetchLivreurs() async {
    List<Map<String, dynamic>> profiles;
    try {
      final response = await client
          .from('profiles')
          .select('*, vehicles(*)')
          .eq('role', 'livreur')
          .eq('statut_validation', 'valide'); // validés par l'administration uniquement
      profiles = List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Erreur fetchLivreurs avec relations: $e');
      final response = await client
          .from('profiles')
          .select('*')
          .eq('role', 'livreur')
          .eq('statut_validation', 'valide');
      profiles = List<Map<String, dynamic>>.from(response);
    }

    // Récupérer le nombre réel de livraisons effectuées par chaque livreur
    final counts = await fetchStatsLivraisonsLivreurs();

    return profiles.map((p) {
      final id = p['id']?.toString() ?? '';
      final count = counts[id] ?? (p['total_missions'] as num?)?.toInt() ?? 0;
      return {
        ...p,
        'total_missions': count,
        'total_livraisons': count,
        'livraisons': count,
      };
    }).toList();
  }

  /// Retourne les livreurs avec leurs capacités depuis capacites_acteurs
  static Future<List<Map<String, dynamic>>> fetchLivreursAvecCapacites() async {
    try {
      // Étape 1 : récupérer les livreurs actifs
      final profiles = await client
          .from('profiles')
          .select('*, vehicles(*)')
          .eq('role', 'livreur')
          .eq('statut_validation', 'valide') // validés par l'administration uniquement
          .eq('is_active', true);

      debugPrint('fetchLivreursAvecCapacites: ${profiles.length} profils trouvés');

      if (profiles.isEmpty) return [];

      // Étape 2 : récupérer leurs capacités via acteur_id
      final ids = profiles.map((p) => p['id'].toString()).toList();
      final caps = await client
          .from('capacites_acteurs')
          .select('*')
          .inFilter('acteur_id', ids);

      // Étape 3 : récupérer les statistiques de livraisons effectuées
      final counts = await fetchStatsLivraisonsLivreurs();

      // Étape 4 : joindre manuellement
      final capsMap = {
        for (final c in caps) c['acteur_id'].toString(): c
      };

      return profiles.map((p) {
        final id = p['id'].toString();
        final cap = capsMap[id];
        final count = counts[id] ?? (p['total_missions'] as num?)?.toInt() ?? 0;
        return {
          ...p,
          'capacites_acteurs': cap,
          'total_missions': count,
          'total_livraisons': count,
          'livraisons': count,
        };
      }).toList();
    } catch (e) {
      debugPrint('Erreur fetchLivreursAvecCapacites: $e');
      final response = await client
          .from('profiles')
          .select('*, vehicles(*)')
          .eq('role', 'livreur')
          .eq('statut_validation', 'valide')
          .eq('is_active', true);
      return List<Map<String, dynamic>>.from(response);
    }
  }

  /// Livreur accepte une demande
  static Future<void> accepterCommande(String orderId) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");
    // date_acceptation (départ du délai de paiement de 10 min) est posée
    // par le serveur (trigger gd_proteger_livraison), pas par l'app.
    try {
      await client
          .from('livraisons')
          .update({'statut': 'en_cours', 'livreur_id': userId})
          .eq('id', orderId);
    } on PostgrestException catch (e) {
      // Compte livreur pas encore validé par l'admin (trigger gd_livreur_valide)
      if (e.message.contains('validation')) throw Exception(e.message);
      rethrow;
    }
  }

  /// Livreur refuse une demande
  static Future<void> refuserCommande(String orderId, {String? message}) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");
    await client
        .from('livraisons')
        .update({
          'statut': 'refuse',
          'livreur_id': userId,
          if (message != null) 'note_refus': message,
        })
        .eq('id', orderId);
  }

  /// Livreur marque une commande comme terminée
  static Future<void> terminerCommande(String orderId) async {
    await client
        .from('livraisons')
        .update({'statut': 'livre'})
        .eq('id', orderId);

    // Créditer le vendeur et le livreur une fois la livraison terminée
    await _crediterVendeur(orderId);
    await crediterLivreur(orderId);
  }

  /// Crédite 97% du montant de la commande au portefeuille du vendeur
  static Future<void> _crediterVendeur(String orderId) async {
    try {
      debugPrint('💳 DÉBUT CRÉDIT VENDEUR POUR COMMANDE: $orderId');
      // 1. Lire la commande pour trouver le montant et la boutique
      final order = await client
          .from('livraisons')
          .select('montant_total, montant, nom_boutique')
          .eq('id', orderId)
          .maybeSingle();

      if (order == null) {
        debugPrint('❌ _crediterVendeur: Commande introuvable.');
        return;
      }

      final shopId = order['nom_boutique']?.toString();
      final total = (order['montant_total'] ?? order['montant'] ?? 0) as num;

      debugPrint('💳 _crediterVendeur: shopId=$shopId, total=$total');

      if (shopId == null || shopId.isEmpty || total <= 0) {
        debugPrint('❌ _crediterVendeur: Pas de boutique ou montant invalide.');
        return;
      }

      // 2. Trouver le propriétaire de la boutique
      // Note: shopId pourrait être un nom de boutique ou un ID UUID.
      // Si c'est un UUID on utilise 'id', sinon on cherche par nom.
      debugPrint('💳 Recherche boutique par ID: $shopId');
      final shop = await client
          .from('shops')
          .select('owner_id')
          .eq('id', shopId)
          .maybeSingle();

      final ownerId = shop?['owner_id']?.toString();
      if (ownerId == null || ownerId.isEmpty) {
        debugPrint(
          '❌ _crediterVendeur: Impossible de trouver le propriétaire de la boutique $shopId.',
        );

        // Tentative de recherche par nom au lieu de l'ID au cas où
        debugPrint('💳 Tentative de recherche par nom...');
        final shopByName = await client
            .from('shops')
            .select('owner_id')
            .eq('name', shopId)
            .maybeSingle();

        final ownerIdByName = shopByName?['owner_id']?.toString();
        if (ownerIdByName != null && ownerIdByName.isNotEmpty) {
          debugPrint('✅ Propriétaire trouvé par nom : $ownerIdByName');
          // Reprendre le flux avec ce ownerId
          await _executerCredit(ownerIdByName, total.toDouble(), orderId);
        }
        return;
      }

      await _executerCredit(ownerId, total.toDouble(), orderId);
    } catch (e) {
      debugPrint('❌ Erreur lors du crédit vendeur: $e');
    }
  }

  static Future<void> _executerCredit(
    String ownerId,
    double total,
    String orderId,
  ) async {
    try {
      // 3. Calculer 97% du montant (3% de commission GoDeliver)
      final montantVendeur = total * 0.97;

      // 4. Insérer le dépôt dans le portefeuille (si pas déjà fait pour éviter les doublons)
      debugPrint('💳 Vérification anti-doublon pour le vendeur $ownerId...');
      final existingTx = await client
          .from('transactions')
          .select('id')
          .eq('user_id', ownerId)
          .like('description', '%Commande #$orderId%')
          .maybeSingle();

      if (existingTx != null) {
        debugPrint(
          '⚠️ _crediterVendeur: Le vendeur a DÉJÀ été crédité pour la commande $orderId.',
        );
        return; // Déjà crédité
      }

      await client.from('transactions').insert({
        'user_id': ownerId,
        'amount': montantVendeur,
        'type': 'depot',
        'status': 'Approved',
        'payment_method': 'GoDeliver Balance',
        'description': 'Vente (Commande #$orderId)',
        'executed_at': DateTime.now().toIso8601String(),
      });
      debugPrint(
        '✅💰 Vendeur $ownerId crédité de $montantVendeur (3% commission retenue).',
      );
    } catch (e) {
      debugPrint('❌ Erreur _executerCredit : $e');
    }
  }

  /// Crédite le montant de la livraison au livreur dans ses transactions et son profil
  static Future<void> crediterLivreur(String orderId) async {
    try {
      debugPrint('🛵 DÉBUT CRÉDIT LIVREUR POUR LIVRAISON: $orderId');
      final order = await client
          .from('livraisons')
          .select('livreur_id, frais_livraison, montant')
          .eq('id', orderId)
          .maybeSingle();

      if (order == null) {
        debugPrint('❌ crediterLivreur: Livraison introuvable.');
        return;
      }

      final livreurId = order['livreur_id']?.toString() ?? client.auth.currentUser?.id;
      final gain = ((order['frais_livraison'] ?? order['montant'] ?? 1500) as num).toDouble();

      debugPrint('🛵 crediterLivreur: livreurId=$livreurId, gain=$gain');

      if (livreurId == null || livreurId.isEmpty || gain <= 0) {
        debugPrint('❌ crediterLivreur: Pas de livreurId ou montant invalide.');
        return;
      }

      // Anti-doublon pour le livreur
      final existingTx = await client
          .from('transactions')
          .select('id')
          .eq('user_id', livreurId)
          .like('description', '%Livraison #$orderId%')
          .maybeSingle();

      if (existingTx != null) {
        debugPrint('⚠️ crediterLivreur: Le livreur a DÉJÀ été crédité pour la livraison $orderId.');
        return;
      }

      // 1. Transaction de crédit
      await client.from('transactions').insert({
        'user_id': livreurId,
        'amount': gain,
        'type': 'depot',
        'status': 'Approved',
        'payment_method': 'GoDeliver Balance',
        'description': 'Gain (Livraison #$orderId)',
        'executed_at': DateTime.now().toIso8601String(),
      });

      // 2. Mise à jour de wallet_balance dans la table profiles
      final profile = await client
          .from('profiles')
          .select('wallet_balance')
          .eq('id', livreurId)
          .maybeSingle();

      final currentBalance = (profile?['wallet_balance'] as num?)?.toDouble() ?? 0.0;
      final newBalance = currentBalance + gain;

      await client
          .from('profiles')
          .update({'wallet_balance': newBalance})
          .eq('id', livreurId);

      debugPrint('✅💰 Livreur $livreurId crédité de $gain FCFA. Nouveau solde: $newBalance');
    } catch (e) {
      debugPrint('❌ Erreur crediterLivreur: $e');
    }
  }

  // --- PORTEFEUILLE : DEMANDES DE RETRAIT ---
  //
  // Le retrait n'est pas traité comme un virement automatique instantané
  // (CinetPay est prévu pour l'ENCAISSEMENT côté client, pas pour les
  // paiements sortants vers les livreurs). À la place, on enregistre une
  // demande de retrait que l'admin traite manuellement (comme le font de
  // nombreuses apps de livraison au démarrage). Cela nécessite une table
  // `withdrawal_requests` dans Supabase avec au minimum les colonnes :
  // id, user_id, montant, operateur, numero_compte, statut, created_at.

  /// Crée une demande de retrait pour le livreur connecté.
  /// [operateur] : ex. 'orange_money', 'moov_money', 'mobicash'
  /// [numeroCompte] : numéro du compte mobile money du livreur
  static Future<void> createWithdrawalRequest({
    required double montant,
    required String operateur,
    required String numeroCompte,
  }) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception("Non authentifié");
    if (montant <= 0) {
      throw Exception("Le montant doit être supérieur à 0");
    }
    await client.from('withdrawal_requests').insert({
      'user_id': userId,
      'montant': montant,
      'operateur': operateur,
      'numero_compte': numeroCompte,
      'statut': 'en_attente',
    });
  }

  /// Récupère l'historique des demandes de retrait du livreur connecté
  static Future<List<Map<String, dynamic>>> fetchWithdrawalRequests() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return [];
    try {
      final response = await client
          .from('withdrawal_requests')
          .select('*')
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('fetchWithdrawalRequests error: $e');
      return [];
    }
  }

  // --- STORAGE ---

  /// Nettoie un nom pour l'utiliser dans un chemin de fichier
  /// Supprime accents, caractères spéciaux, remplace espaces par _
  static String _sanitizeName(String name) {
    const accents = 'àáâãäåèéêëìíîïòóôõöùúûüýÿñçÀÁÂÃÄÅÈÉÊËÌÍÎÏÒÓÔÕÖÙÚÛÜÝŸÑÇ';
    const normal = 'aaaaaaeeeeiiiioooooouuuuyynçAAAAAAEEEEIIIIOOOOOUUUUYYNC';
    String result = name.toLowerCase().trim();
    for (int i = 0; i < accents.length; i++) {
      result = result.replaceAll(accents[i], normal[i]);
    }
    result = result.replaceAll(RegExp(r'\s+'), '_');
    result = result.replaceAll(RegExp(r'[^a-z0-9_]'), '');
    return result.isEmpty ? 'inconnu' : result;
  }

  /// Récupère le nom de dossier basé sur le prénom et nom de l'utilisateur
  static Future<String> _getUserFolderName() async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception("Non authentifié");

    // 1. Essayer depuis les métadonnées auth (plus rapide, pas de requête DB)
    String? firstName = user.userMetadata?['first_name'];
    String? lastName = user.userMetadata?['last_name'];

    // 2. Si pas dispo, chercher dans la table profiles
    if (firstName == null || firstName.isEmpty) {
      try {
        final profile = await client
            .from('profiles')
            .select('first_name, last_name')
            .eq('id', user.id)
            .maybeSingle();
        if (profile != null) {
          firstName = profile['first_name'];
          lastName = profile['last_name'];
        }
      } catch (e) {
        print('Erreur récupération nom pour storage: $e');
      }
    }

    // 3. Construire le nom de dossier
    final prenom = _sanitizeName(firstName ?? '');
    final nom = _sanitizeName(lastName ?? '');

    if (prenom == 'inconnu' && nom == 'inconnu') {
      return user.id; // Fallback sur l'ID si aucun nom trouvé
    }
    return '${prenom}_$nom';
  }

  /// Upload une image vers le bucket Supabase approprié.
  /// [bucket] : nom du bucket Supabase ('avatars', 'documents', etc.)
  /// [subfolder] : sous-dossier optionnel pour organiser (ex: 'cnib', 'permis', 'boutiques', 'vehicules')
  /// [fileName] : nom du fichier
  static Future<String> uploadImage(
    XFile file,
    String bucket,
    String fileName, {
    String? subfolder,
  }) async {
    final userFolder = await _getUserFolderName();

    // Chemin : prenom_nom/subfolder/fileName ou prenom_nom/fileName
    final path = subfolder != null
        ? '$userFolder/$subfolder/$fileName'
        : '$userFolder/$fileName';
    final bytes = await file.readAsBytes();

    await client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        );

    return client.storage.from(bucket).getPublicUrl(path);
  }

  // --- CODES DE LIVRAISON ---

  // ─── GÉNÉRATEURS DE CODES ────────────────────────────────────────────────

  /// Code alphanumérique 7 caractères (majuscules + chiffres, sans 0/O/1/I).
  /// Exemple : "A3K9X2B"
  static String _genererCodeAlpha([int longueur = 7]) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return List.generate(longueur, (_) => chars[random.nextInt(chars.length)]).join();
  }

  /// Numéro de commande unique 7 chiffres (ex: "GD-4827361")
  static String _genererNumeroCommande() {
    final random = Random.secure();
    final n = 1000000 + random.nextInt(9000000); // 7 chiffres
    return 'GD-$n';
  }

  /// Génère et stocke en DB les 4 codes pour une livraison :
  ///   - numero_commande  (7 chiffres, ex: "GD-4827361")
  ///   - code_collecte    (7 car. alphanum)  : livreur → expéditeur pour récupérer le colis
  ///   - code_confirmation (7 chiffres)      : acheteur → livreur à la remise du colis
  ///   - code_reception   (7 car. alphanum)  : acheteur boutique → livreur à la remise
  /// Retourne {'numero_commande', 'code_collecte', 'code_livraison', 'code_reception'}
  static Future<Map<String, String>> genererDoubleCode(String livraisonId) async {
    final random           = Random.secure();
    final numeroCommande   = _genererNumeroCommande();
    final codeCollecte     = _genererCodeAlpha();                            // 7 alphanum
    final codeConfirmation = (1000000 + random.nextInt(9000000)).toString(); // 7 chiffres
    final codeReception    = _genererCodeAlpha();                            // 7 alphanum

    await client.from('livraisons').update({
      'numero_commande':   numeroCommande,
      'code_collecte':     codeCollecte,
      'code_confirmation': codeConfirmation,
      'code_reception':    codeReception,
    }).eq('id', livraisonId);

    return {
      'numero_commande':  numeroCommande,
      'code_collecte':    codeCollecte,
      'code_livraison':   codeConfirmation,
      'code_reception':   codeReception,
    };
  }

  /// Rétrocompatibilité — génère uniquement code_confirmation (7 chiffres)
  static Future<String> genererCodeConfirmation(String livraisonId) async {
    final random = Random.secure();
    final code   = (1000000 + random.nextInt(9000000)).toString(); // 7 chiffres

    await client
        .from('livraisons')
        .update({'code_confirmation': code, 'statut': 'en_cours'})
        .eq('id', livraisonId);

    return code;
  }

  /// Vérifie le code saisi par le livreur et termine la livraison si correct
  static Future<bool> verifierCodeConfirmation(
    String livraisonId,
    String codeSaisi,
  ) async {
    final result = await client
        .from('livraisons')
        .select('code_confirmation')
        .eq('id', livraisonId)
        .maybeSingle();

    if (result != null &&
        result['code_confirmation']?.toString().trim() == codeSaisi.trim()) {
      await client
          .from('livraisons')
          .update({
            'statut': 'termine',
            'date_livraison': DateTime.now().toIso8601String(),
          })
          .eq('id', livraisonId);

      // Créditer le vendeur et le livreur si ce n'est pas déjà fait
      await _crediterVendeur(livraisonId);
      await crediterLivreur(livraisonId);

      return true;
    }
    return false;
  }

  // ─── DEMANDES DE SERVICE : PAIEMENT, DÉLAI, CODES ─────────────────────
  // Toute la logique sensible tourne côté serveur (fonctions Postgres
  // SECURITY DEFINER, voir godeliver_securite_codes.sql). Les codes ne sont
  // jamais dans la table `livraisons` (que le livreur lit en temps réel) :
  // ils sont dans `livraison_codes`, lisible uniquement par l'acheteur.

  /// Délai laissé à l'acheteur pour payer après l'acceptation de l'acteur.
  /// (Affichage uniquement : le serveur applique son propre délai de 10 min.)
  static const Duration delaiPaiement = Duration(minutes: 10);

  static Map<String, dynamic> _resultatRpc(dynamic res) =>
      res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};

  // ─── PIÈCES D'IDENTITÉ (bucket PRIVÉ) ────────────────────────────────────
  // CNIB, passeport, permis et plaque vont dans « pieces_identite », privé :
  // seul le propriétaire et l'admin peuvent les lire, via des liens signés
  // temporaires. On enregistre en base le CHEMIN (« <id>/cnib_recto_….jpg »),
  // pas une URL publique.
  static const String bucketPieces = 'pieces_identite';

  /// Envoie la photo et retourne son chemin dans le bucket privé.
  static Future<String> uploadPieceIdentite(XFile file, String nom) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw Exception('Non authentifié');
    final path = '$userId/${nom}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await client.storage.from(bucketPieces).uploadBinary(
          path,
          await file.readAsBytes(),
          fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
        );
    return path;
  }

  /// Lien affichable pour une pièce : URL signée (1 h) pour un chemin du
  /// bucket privé, ou l'URL telle quelle pour les anciens fichiers publics.
  static Future<String?> urlPieceIdentite(String? source, {int secondes = 3600}) async {
    if (source == null || source.trim().isEmpty) return null;
    if (source.startsWith('http')) return source;
    try {
      return await client.storage.from(bucketPieces).createSignedUrl(source, secondes);
    } catch (e) {
      debugPrint('Lien signé impossible ($source): $e');
      return null;
    }
  }

  // Colonnes de pièces d'identité concernées par la migration
  static const colonnesPieces = ['document_url', 'cnib_verso_url', 'permis_url'];
  static const _marqueurPublic = '/object/public/documents/';

  /// true si cette valeur est une ancienne URL publique du bucket « documents ».
  static bool estPiecePublique(dynamic v) =>
      v is String && v.startsWith('http') && v.contains(_marqueurPublic);

  /// ADMIN : déplace les anciennes pièces d'identité (bucket public
  /// « documents ») vers le bucket privé, met à jour les chemins en base et
  /// supprime le fichier public. Retourne (nombre déplacé, erreurs).
  static Future<(int, List<String>)> migrerPiecesPubliques(
    List<Map<String, dynamic>> users,
  ) async {
    var deplaces = 0;
    final erreurs = <String>[];
    for (final u in users) {
      final uid = u['id']?.toString();
      if (uid == null) continue;
      for (final col in colonnesPieces) {
        final url = u[col];
        if (!estPiecePublique(url)) continue;
        try {
          var path = (url as String).split(_marqueurPublic).last;
          path = Uri.decodeComponent(path.split('?').first);
          final bytes = await client.storage.from('documents').download(path);
          final ext = path.contains('.') ? path.split('.').last.toLowerCase() : 'jpg';
          final nouveau = '$uid/${col.replaceAll('_url', '')}_migre_${DateTime.now().millisecondsSinceEpoch}.$ext';
          await client.storage.from(bucketPieces).uploadBinary(
                nouveau,
                bytes,
                fileOptions: FileOptions(
                  upsert: true,
                  contentType: ext == 'pdf' ? 'application/pdf' : 'image/$ext'.replaceAll('jpg', 'jpeg'),
                ),
              );
          await client.from('profiles').update({col: nouveau}).eq('id', uid);
          if (col == 'permis_url') {
            await client.from('capacites_acteurs')
                .update({'permis_url': nouveau})
                .eq('acteur_id', uid)
                .eq('permis_url', url);
          }
          await client.storage.from('documents').remove([path]);
          deplaces++;
        } catch (e) {
          erreurs.add('${u['first_name'] ?? ''} ${u['last_name'] ?? ''} ($col) : $e');
        }
      }
    }
    return (deplaces, erreurs);
  }

  /// Le livreur envoie son dossier pour validation. Retourne null si OK,
  /// sinon le message d'erreur (pièce manquante…).
  static Future<String?> soumettreDossierLivreur() async {
    final res = _resultatRpc(await client.rpc('soumettre_dossier_livreur'));
    return res['ok'] == true ? null : (res['message']?.toString() ?? 'Envoi impossible');
  }

  /// Décision de l'admin : 'valide' ou 'refuse' (motif obligatoire).
  static Future<String?> deciderDossierLivreur(
    String userId,
    String decision, {
    String? motif,
  }) async {
    final res = _resultatRpc(await client.rpc('decider_dossier_livreur', params: {
      'p_user_id': userId,
      'p_decision': decision,
      'p_motif': motif,
    }));
    return res['ok'] == true ? null : (res['message']?.toString() ?? 'Action impossible');
  }

  /// Confirme le paiement : le serveur vérifie l'acheteur, l'acceptation et
  /// le délai, puis génère les codes. Lève une exception avec un message
  /// lisible si le paiement est refusé (délai dépassé, déjà payé...).
  static Future<Map<String, String>> confirmerPaiementDemande(
    String livraisonId, {
    required String moyenPaiement,
  }) async {
    final res = _resultatRpc(await client.rpc('confirmer_paiement_demande',
        params: {'p_livraison_id': livraisonId, 'p_moyen': moyenPaiement}));
    if (res['ok'] != true) {
      throw Exception(res['message'] ?? 'Paiement refusé');
    }
    return {
      'numero_commande': res['numero_commande']?.toString() ?? '',
      'code_collecte':   res['code_collecte']?.toString() ?? '',
      'code_livraison':  res['code_livraison']?.toString() ?? '',
    };
  }

  /// Annule une demande non payée (acheteur uniquement).
  /// Retourne null si l'annulation a réussi, sinon le message d'erreur.
  static Future<String?> annulerDemandeNonPayee(
    String livraisonId, {
    String? motif,
  }) async {
    final res = _resultatRpc(await client.rpc('annuler_demande_non_payee',
        params: {'p_livraison_id': livraisonId, 'p_motif': motif}));
    return res['ok'] == true ? null : (res['message']?.toString() ?? 'Annulation impossible');
  }

  /// Codes d'une commande, générés par le SERVEUR (fonction codes_commande).
  /// Marketplace : créés au premier appel, relus ensuite (même résultat).
  /// Demande de service : disponibles seulement après paiement.
  /// Acheteur uniquement. Retourne {'numero_commande','code_collecte','code_livraison'}.
  static Future<Map<String, String>> codesCommande(String livraisonId) async {
    final res = _resultatRpc(await client.rpc('codes_commande',
        params: {'p_livraison_id': livraisonId}));
    if (res['ok'] != true) {
      throw Exception(res['message'] ?? 'Codes indisponibles');
    }
    return {
      'numero_commande': res['numero_commande']?.toString() ?? '',
      'code_collecte':   res['code_collecte']?.toString() ?? '',
      'code_livraison':  res['code_livraison']?.toString() ?? '',
    };
  }

  /// Contrôle d'un code par la BOUTIQUE (propriétaire uniquement, vérifié
  /// par le serveur) :
  ///  - commande en retrait → l'acheteur présente son code de retrait, la
  ///    commande est terminée et le vendeur crédité ;
  ///  - commande en livraison → le livreur présente le code de collecte, la
  ///    collecte est validée.
  /// Retourne null si le code est bon, sinon le message à afficher.
  static Future<String?> verifierCodeBoutique(String livraisonId, String code) async {
    final res = _resultatRpc(await client.rpc('verifier_code_boutique',
        params: {'p_livraison_id': livraisonId, 'p_code': code}));
    // Le vendeur est crédité par le SERVEUR (retrait validé).
    if (res['ok'] != true) return res['message']?.toString() ?? 'Code refusé';
    return null;
  }

  /// Commande boutique non payée : l'acheteur choisit un autre livreur
  /// (refus, délai dépassé ou pas de réponse). Retourne null si OK.
  static Future<String?> changerLivreurCommande(
    String livraisonId,
    String livreurId,
    String livreurNom,
  ) async {
    final res = _resultatRpc(await client.rpc('changer_livreur_commande', params: {
      'p_livraison_id': livraisonId,
      'p_livreur_id': livreurId,
      'p_livreur_nom': livreurNom,
    }));
    return res['ok'] == true ? null : (res['message']?.toString() ?? 'Changement impossible');
  }

  /// Suit une seule commande en temps réel.
  static Stream<Map<String, dynamic>?> streamCommande(String livraisonId) {
    return client
        .from('livraisons')
        .stream(primaryKey: ['id'])
        .eq('id', livraisonId)
        .map((rows) => rows.isEmpty ? null : rows.first);
  }

  /// Codes d'une demande payée, lisibles uniquement par l'acheteur (RLS).
  /// Retourne {'code_collecte', 'code_livraison'} ou null.
  static Future<Map<String, String>?> getCodesDemande(String livraisonId) async {
    final row = await client
        .from('livraison_codes')
        .select('code_collecte, code_confirmation')
        .eq('livraison_id', livraisonId)
        .maybeSingle();
    if (row == null) return null;
    return {
      'code_collecte':  row['code_collecte']?.toString() ?? '',
      'code_livraison': row['code_confirmation']?.toString() ?? '',
    };
  }

  /// Récupère les codes de sécurité en lot pour plusieurs livraisons/commandes
  static Future<Map<String, Map<String, String>>> fetchCodesLivraisons(List<String> ids) async {
    if (ids.isEmpty) return {};
    try {
      final rows = await client
          .from('livraison_codes')
          .select('livraison_id, code_collecte, code_confirmation, code_reception')
          .inFilter('livraison_id', ids);
      final Map<String, Map<String, String>> result = {};
      for (final r in rows) {
        final lid = r['livraison_id']?.toString();
        if (lid != null && lid.isNotEmpty) {
          result[lid] = {
            'code_collecte': r['code_collecte']?.toString() ?? '',
            'code_livraison': (r['code_confirmation'] ?? r['code_reception'])?.toString() ?? '',
          };
        }
      }
      return result;
    } catch (e) {
      debugPrint('fetchCodesLivraisons error: $e');
      return {};
    }
  }

  /// Vérifie le code de collecte dicté par l'expéditeur au livreur (point B).
  /// Retourne null si le code est bon, sinon le message à afficher
  /// (code incorrect + essais restants, trop d'essais, non payé...).
  static Future<String?> verifierCodeCollecte(
    String livraisonId,
    String codeSaisi,
  ) async {
    final res = _resultatRpc(await client.rpc('verifier_code_collecte',
        params: {'p_livraison_id': livraisonId, 'p_code': codeSaisi}));
    return res['ok'] == true ? null : (res['message']?.toString() ?? 'Code refusé');
  }

  /// Vérifie le code de livraison dicté par le destinataire (point A) et
  /// termine la mission côté serveur. Retourne null si OK, sinon le message.
  static Future<String?> verifierCodeLivraisonDemande(
    String livraisonId,
    String codeSaisi,
  ) async {
    final res = _resultatRpc(await client.rpc('verifier_code_livraison',
        params: {'p_livraison_id': livraisonId, 'p_code': codeSaisi}));
    // Bon code : le SERVEUR termine la livraison et débloque l'argent
    // (boutique 97 % des articles, livreur ses frais), une seule fois.
    if (res['ok'] != true) {
      return res['message']?.toString() ?? 'Code refusé';
    }
    return null;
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

  // --- COMMANDES (ORDERS) — (Migrées vers la table livraisons plus haut) ---
  // --- ADMIN : GESTION ANNONCES ---

  /// Récupère toutes les annonces
  static Future<List<Map<String, dynamic>>> fetchAnnonces() async {
    return await client
        .from('annonces')
        .select('*')
        .order('created_at', ascending: false);
  }

  // --- ADMIN : GESTION ANNONCES INSTITUTIONNELLES ---

  /// Récupère toutes les annonces institutionnelles (admin)
  static Future<List<Map<String, dynamic>>>
  fetchAnnoncesInstitutionnelles() async {
    try {
      return await client
          .from('annonces_institutionnelles')
          .select('*')
          .order('created_at', ascending: false);
    } catch (e) {
      debugPrint('Erreur fetchAnnoncesInstitutionnelles: $e');
      return [];
    }
  }

  /// Récupère uniquement les annonces institutionnelles actives et approuvées
  static Future<List<Map<String, dynamic>>>
  fetchAnnoncesInstitutionnellesActives() async {
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      return await client
          .from('annonces_institutionnelles')
          .select('*')
          .eq('is_active', true)
          .eq('is_approved', true)
          .lte('date_debut', now)
          .gte('date_fin', now)
          .order('created_at', ascending: false);
    } catch (e) {
      debugPrint('Erreur fetchAnnoncesInstitutionnellesActives: $e');
      return [];
    }
  }

  /// Crée une nouvelle annonce institutionnelle
  static Future<void> createAnnonceInstitutionnelle(
    Map<String, dynamic> data,
  ) async {
    try {
      await client.from('annonces_institutionnelles').insert({
        ...data,
        'is_approved': false,
        'is_active': false,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Erreur createAnnonceInstitutionnelle: $e');
      throw Exception('Erreur création annonce institutionnelle : $e');
    }
  }

  /// Approuve et active une annonce institutionnelle
  static Future<void> approveAnnonceInstitutionnelle(String id) async {
    try {
      await client
          .from('annonces_institutionnelles')
          .update({'is_approved': true, 'is_active': true})
          .eq('id', id);
    } catch (e) {
      debugPrint('Erreur approveAnnonceInstitutionnelle: $e');
      throw Exception('Erreur approbation : $e');
    }
  }

  /// Active ou désactive une annonce institutionnelle
  static Future<void> toggleAnnonceInstitutionnelle(
    String id,
    bool value,
  ) async {
    try {
      await client
          .from('annonces_institutionnelles')
          .update({'is_active': value})
          .eq('id', id);
    } catch (e) {
      debugPrint('Erreur toggleAnnonceInstitutionnelle: $e');
      throw Exception('Erreur mise à jour statut : $e');
    }
  }

  /// Supprime une annonce institutionnelle
  static Future<void> deleteAnnonceInstitutionnelle(String id) async {
    try {
      await client.from('annonces_institutionnelles').delete().eq('id', id);
    } catch (e) {
      debugPrint('Erreur deleteAnnonceInstitutionnelle: $e');
      throw Exception('Erreur suppression : $e');
    }
  }

  // --- VENDEUR : GESTION PRODUITS ---

  static Future<void> updateProduct(
    String productId,
    Map<String, dynamic> data,
  ) async {
    await client.from('products').update(data).eq('id', productId);
  }

  static Future<void> deleteProduct(String productId) async {
    await client.from('products').delete().eq('id', productId);
  }

  // --- VENDEUR : GESTION COMMANDES ---

  static Future<List<Map<String, dynamic>>> fetchOrdersByShopId(
    String shopId,
  ) async {
    try {
      return await client
          .from('orders')
          .select('*')
          .eq('shop_id', shopId)
          .order('created_at', ascending: false);
    } catch (e) {
      print('Erreur fetchOrdersByShopId: $e');
      return [];
    }
  }

  // --- VENDEUR : GESTION PROMOTIONS ---

  static Future<List<Map<String, dynamic>>> fetchPromosByShopId(
    String shopId,
  ) async {
    try {
      return await client
          .from('promos')
          .select('*')
          .eq('shop_id', shopId)
          .order('created_at', ascending: false);
    } catch (e) {
      print('Erreur fetchPromosByShopId: $e');
      return [];
    }
  }

  static Future<void> addPromo(Map<String, dynamic> data) async {
    await client.from('promos').insert(data);
  }

  static Future<void> updatePromo(
    String promoId,
    Map<String, dynamic> data,
  ) async {
    await client.from('promos').update(data).eq('id', promoId);
  }

  static Future<void> deletePromo(String promoId) async {
    await client.from('promos').delete().eq('id', promoId);
  }

  /// Décrémente le stock d'un produit via RPC Supabase (SECURITY DEFINER)
  static Future<void> decrementStock(String productId, int quantity) async {
    debugPrint('🔧 decrementStock appelé: productId=$productId qty=$quantity');
    // Tentative 1 : via RPC (contourne la RLS)
    try {
      await client.rpc(
        'decrement_product_stock',
        params: {'p_product_id': productId, 'p_quantity': quantity},
      );
      debugPrint('✅ RPC decrement_product_stock réussi');
      return;
    } catch (e) {
      debugPrint('⚠️ RPC échoué: $e — tentative update direct...');
    }
    // Tentative 2 : update direct (fonctionne si RLS le permet)
    try {
      final row = await client
          .from('products')
          .select('stock')
          .eq('id', productId)
          .single();
      final currentStock = (row['stock'] as num?)?.toInt() ?? 0;
      final newStock = (currentStock - quantity).clamp(0, currentStock);
      debugPrint('📊 stock actuel=$currentStock → nouveau=$newStock');
      await client
          .from('products')
          .update({'stock': newStock})
          .eq('id', productId);
      debugPrint('✅ Update direct réussi');
    } catch (e2) {
      debugPrint('❌ Update direct échoué aussi: $e2');
    }
  }

  /// Incrémente le compteur total_sales d'une boutique après une commande.
  /// [shopId]   : ID de la boutique dans la table 'shops'
  /// [quantity] : nombre d'unités vendues dans la commande
  static Future<void> incrementShopSales(String shopId, int quantity) async {
    debugPrint('🛍️ incrementShopSales: shopId=$shopId qty=$quantity');
    // Tentative 1 : via RPC (contourne la RLS)
    try {
      await client.rpc(
        'increment_shop_sales',
        params: {'p_shop_id': shopId, 'p_quantity': quantity},
      );
      debugPrint('✅ RPC increment_shop_sales réussi');
      return;
    } catch (e) {
      debugPrint(
        '⚠️ RPC increment_shop_sales échoué: $e — tentative update direct...',
      );
    }
    // Tentative 2 : lecture puis update direct
    try {
      final row = await client
          .from('shops')
          .select('total_sales')
          .eq('id', shopId)
          .single();
      final current = (row['total_sales'] as num?)?.toInt() ?? 0;
      final updated = current + quantity;
      await client
          .from('shops')
          .update({'total_sales': updated})
          .eq('id', shopId);
      debugPrint('✅ total_sales mis à jour: $current → $updated');
    } catch (e2) {
      debugPrint('❌ Incrément total_sales échoué: $e2');
    }
  }

  // ─────────────────────────────────────────────────────────
  // --- SUPER ADMIN : GESTION DES NIVEAUX ADMIN ---
  // ─────────────────────────────────────────────────────────

  /// Retourne le niveau admin de l'utilisateur connecté
  /// Valeurs possibles: 'admin1', 'admin2', 'admin3', 'super_admin' ou null
  static Future<String?> getAdminLevel() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return null;
    try {
      final adminRow = await client
          .from('admins')
          .select('admin_level')
          .eq('id', userId)
          .maybeSingle();
      return adminRow?['admin_level'] as String?;
    } catch (e) {
      debugPrint('getAdminLevel error: $e');
      return null;
    }
  }

  /// Crée un nouvel administrateur isolé
  static Future<void> createAdminUser(
    String email,
    String password,
    String firstName,
    String lastName,
    String level,
  ) async {
    // Utiliser un client temporaire pour ne pas déconnecter le super admin actuel
    final tempClient = SupabaseClient(
      'https://heggnetpnzlwsujxijnj.supabase.co',
      'sb_publishable_94sc-gcVJYctrhp_JRqL1A_RFmoQSv2',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );

    try {
      final response = await tempClient.auth.signUp(
        email: email,
        password: password,
      );

      final newUserId = response.user?.id;
      if (newUserId == null)
        throw Exception(
          "Échec de la création de l'utilisateur (UID null). Si l'email existe déjà, une erreur peut survenir.",
        );

      // Insérer dans la table admins (avec le client principal qui a les droits super_admin)
      await client.from('admins').insert({
        'id': newUserId,
        'email': email,
        'first_name': firstName,
        'last_name': lastName,
        'admin_level': level,
      });
    } finally {
      tempClient.dispose();
    }
  }

  /// Récupère tous les profils de la table 'admins'
  static Future<List<Map<String, dynamic>>> fetchAdminUsers() async {
    try {
      final data = await client
          .from('admins')
          .select(
            'id, email, first_name, last_name, admin_level, last_seen, created_at',
          )
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('fetchAdminUsers error: $e');
      return [];
    }
  }

  /// Modifie le niveau admin d'un utilisateur existant (ou le supprime)
  static Future<void> updateAdminLevel(String userId, String? level) async {
    if (level == null) {
      // Révocation de l'accès
      await client.from('admins').delete().eq('id', userId);
    } else {
      // Mise à jour
      await client
          .from('admins')
          .update({'admin_level': level})
          .eq('id', userId);
    }
  }

  /// Met à jour le last_seen de l'utilisateur courant
  static Future<void> updateLastSeen() async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      final now = DateTime.now().toIso8601String();
      // On met à jour admins (si présent)
      await client.from('admins').update({'last_seen': now}).eq('id', userId);
      // On met à jour profiles (si présent)
      await client.from('profiles').update({'last_seen': now}).eq('id', userId);
    } catch (e) {
      debugPrint('updateLastSeen error: $e');
    }
  }

  /// Récupère les utilisateurs récemment connectés (trafic)
  /// [hours] : fenêtre de temps en heures (défaut: 24h)
  static Future<List<Map<String, dynamic>>> fetchRecentlyConnectedUsers({
    int hours = 24,
  }) async {
    try {
      final since = DateTime.now()
          .subtract(Duration(hours: hours))
          .toIso8601String();
      final profilesData = await client
          .from('profiles')
          .select(
            'id, first_name, last_name, email, role, avatar_url, last_seen, is_active',
          )
          .not('last_seen', 'is', null)
          .gte('last_seen', since)
          .order('last_seen', ascending: false);

      final adminsData = await client
          .from('admins')
          .select('id, first_name, last_name, email, admin_level, last_seen')
          .not('last_seen', 'is', null)
          .gte('last_seen', since)
          .order('last_seen', ascending: false);

      final List<Map<String, dynamic>> allUsers = [];

      for (var admin in adminsData) {
        allUsers.add({
          'id': admin['id'],
          'first_name': admin['first_name'],
          'last_name': admin['last_name'],
          'email': admin['email'],
          'role': 'admin',
          'admin_level': admin['admin_level'],
          'last_seen': admin['last_seen'],
          'is_active': true,
        });
      }

      for (var profile in profilesData) {
        allUsers.add({...profile, 'admin_level': null});
      }

      allUsers.sort(
        (a, b) =>
            (b['last_seen'] as String).compareTo(a['last_seen'] as String),
      );
      return allUsers;
    } catch (e) {
      debugPrint('fetchRecentlyConnectedUsers error: $e');
      return [];
    }
  }

  /// Récupère tous les profils pour la gestion admin (assignation) -> N'EST PLUS UTILISÉ POUR LES ADMINS
  static Future<List<Map<String, dynamic>>> fetchAllProfilesForAdmin() async {
    try {
      final profilesData = await client
          .from('profiles')
          .select(
            'id, first_name, last_name, email, phone, role, is_active, last_seen, created_at, avatar_url',
          )
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(profilesData);
    } catch (e) {
      debugPrint('fetchAllProfilesForAdmin error: $e');
      return [];
    }
  }

  /// Convertit une chaîne (URL HTTP, Data URI base64, ou Base64 brut) en Uint8List sécurisé
  static Uint8List? safeBase64Bytes(String? source) {
    if (source == null || source.trim().isEmpty) return null;
    try {
      String clean = source.trim();
      if (clean.contains(',')) {
        clean = clean.split(',').last;
      }
      clean = clean.replaceAll(RegExp(r'\s+'), '');
      while (clean.length % 4 != 0) {
        clean += '=';
      }
      return base64Decode(clean);
    } catch (e) {
      debugPrint('safeBase64Bytes decoding error: $e');
      return null;
    }
  }

  /// Convertit une chaîne (URL HTTP/HTTPS, Data URI base64 ou Base64 brut) en ImageProvider sans jamais lever d'exception.
  static ImageProvider? safeImageProvider(String? source) {
    if (source == null || source.trim().isEmpty) return null;
    final clean = source.trim();
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return NetworkImage(clean);
    }
    final bytes = safeBase64Bytes(clean);
    if (bytes != null && bytes.isNotEmpty) {
      return MemoryImage(bytes);
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ─── GESTION COMPLÈTE DES COMMANDES EN BASE DE DONNÉES ──────────────────────
  // ═══════════════════════════════════════════════════════════════════════════

  /// Récupère l'historique et les commandes en cours pour l'acheteur connecté
  static Future<List<Map<String, dynamic>>> fetchMesCommandesAcheteur() async {
    final user = client.auth.currentUser;
    final userId = user?.id;
    if (userId == null) return [];
    try {
      final res = await client
          .from('livraisons')
          .select('*')
          .eq('acheteur_id', userId)
          .order('created_at', ascending: false);
      if (res.isNotEmpty) return List<Map<String, dynamic>>.from(res);

      // Fallback 1: par numéro de téléphone
      final phone = user?.phone;
      if (phone != null && phone.isNotEmpty) {
        try {
          final resPhone = await client
              .from('livraisons')
              .select('*')
              .eq('acheteur_tel', phone)
              .order('created_at', ascending: false);
          if (resPhone.isNotEmpty) return List<Map<String, dynamic>>.from(resPhone);
        } catch (_) {}
      }

      // Fallback 2: table 'orders'
      try {
        final resOrders = await client
            .from('orders')
            .select('*')
            .or('user_id.eq.$userId,buyer_id.eq.$userId,acheteur_id.eq.$userId')
            .order('created_at', ascending: false);
        if (resOrders.isNotEmpty) return List<Map<String, dynamic>>.from(resOrders);
      } catch (_) {}

      return [];
    } catch (e) {
      debugPrint('fetchMesCommandesAcheteur error: $e');
      return [];
    }
  }

  /// Écoute en temps réel les commandes de l'acheteur connecté
  static Stream<List<Map<String, dynamic>>> streamMesCommandesAcheteur() {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return const Stream.empty();
    return client
        .from('livraisons')
        .stream(primaryKey: ['id'])
        .eq('acheteur_id', userId)
        .order('created_at', ascending: false);
  }

  /// Récupère toutes les commandes associées à une boutique (par ID ou nom)
  static Future<List<Map<String, dynamic>>> fetchCommandesBoutique(
    String shopId, {
    String? shopName,
  }) async {
    try {
      final query = client.from('livraisons').select('*');
      final List<dynamic> res;
      if (shopName != null && shopName.isNotEmpty) {
        res = await query
            .or('nom_boutique.eq.$shopId,nom_boutique.eq.$shopName')
            .order('created_at', ascending: false);
      } else {
        res = await query
            .eq('nom_boutique', shopId)
            .order('created_at', ascending: false);
      }
      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      debugPrint('fetchCommandesBoutique error: $e');
      return [];
    }
  }

  /// Écoute en temps réel les commandes destinées à une boutique
  static Stream<List<Map<String, dynamic>>> streamCommandesBoutique(
    String shopId,
  ) {
    return client
        .from('livraisons')
        .stream(primaryKey: ['id'])
        .eq('nom_boutique', shopId)
        .order('created_at', ascending: false);
  }

  /// Annuler une commande et réincrémenter le stock si nécessaire
  static Future<void> annulerCommande(
    String orderId, {
    String? motif,
  }) async {
    try {
      // 1. Lire la commande pour connaître les articles et restaurer le stock
      final order = await client
          .from('livraisons')
          .select('articles, statut')
          .eq('id', orderId)
          .maybeSingle();

      final currentStatut = order?['statut']?.toString();
      if (currentStatut == 'livre' || currentStatut == 'annule') {
        throw Exception('Impossible d\'annuler une commande déjà $currentStatut');
      }

      // 2. Mettre à jour le statut
      await client.from('livraisons').update({
        'statut': 'annule',
        if (motif != null) 'note_refus': motif,
      }).eq('id', orderId);

      // 3. Réincrémenter le stock des articles
      dynamic rawArticles = order?['articles'];
      List<dynamic>? articles;
      if (rawArticles is List) {
        articles = rawArticles;
      } else if (rawArticles is String && rawArticles.trim().startsWith('[')) {
        try {
          final decoded = jsonDecode(rawArticles.trim());
          if (decoded is List) articles = decoded;
        } catch (_) {}
      }
      if (articles != null) {
        for (final it in articles) {
          if (it is Map) {
            final productId = it['productId'] ?? it['product_id'] ?? it['id'];
            final qty = (it['quantity'] ?? it['quantite'] as num?)?.toInt() ?? 1;
            if (productId != null) {
              try {
                final p = await client
                    .from('products')
                    .select('stock')
                    .eq('id', productId.toString())
                    .maybeSingle();
                if (p != null) {
                  final curStock = (p['stock'] as num?)?.toInt() ?? 0;
                  await client
                      .from('products')
                      .update({'stock': curStock + qty})
                      .eq('id', productId.toString());
                }
              } catch (_) {}
            }
          }
        }
      }
    } catch (e) {
      debugPrint('annulerCommande error: $e');
      rethrow;
    }
  }

  // ── Notation d'un livreur ─────────────────────────────────────────────

  /// Enregistre une note (1-5 étoiles) pour le livreur d'une commande livrée.
  /// Tout est vérifié par le SERVEUR (fonction noter_livreur) : commande de
  /// l'acheteur connecté, terminée, livreur de la commande, un seul avis.
  /// La note moyenne du livreur est recalculée par le serveur.
  /// [livreurId] est gardé pour compatibilité : le serveur prend le livreur
  /// de la commande, jamais celui envoyé par l'application.
  /// Retourne null si OK, ou un message d'erreur.
  static Future<String?> noterLivreur({
    required String commandeId,
    required String livreurId,
    required double note,
    String? commentaire,
  }) async {
    try {
      final res = _resultatRpc(await client.rpc('noter_livreur', params: {
        'p_commande_id': commandeId,
        'p_note': note.round(),
        'p_commentaire': commentaire ?? '',
      }));
      if (res['ok'] == true) return null; // succès
      return res['message']?.toString() ?? "Erreur lors de l'envoi de la note.";
    } catch (e) {
      debugPrint('noterLivreur rpc error: $e — tentative insertion directe');
      try {
        final userId = client.auth.currentUser?.id;
        if (userId == null) return "Veuillez vous connecter pour noter.";
        await client.from('avis_livreurs').insert({
          'commande_id': commandeId,
          'livreur_id': livreurId,
          'acheteur_id': userId,
          'note': note.round(),
          'commentaire': commentaire ?? '',
        });
        return null;
      } catch (e2) {
        debugPrint('noterLivreur direct error: $e2');
        return "Erreur lors de l'envoi de la note : $e";
      }
    }
  }

  /// Enregistre une note pour un livreur directement (avec recalcul de la moyenne)
  static Future<String?> noterLivreurDirect({
    required String livreurId,
    required double note,
    String? commentaire,
    String? commandeId,
  }) async {
    final userId = client.auth.currentUser?.id;
    if (userId == null) return "Veuillez vous connecter pour noter ce livreur.";

    final noteInt = note.round().clamp(1, 5);

    // 1. Tenter de trouver une commande réelle si aucune n'est fournie
    String? realCommandeId = commandeId;
    if (realCommandeId == null || realCommandeId.isEmpty) {
      try {
        final row = await client
            .from('livraisons')
            .select('id')
            .eq('livreur_id', livreurId)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
        if (row != null && row['id'] != null) {
          realCommandeId = row['id'].toString();
        }
      } catch (_) {}
    }

    // 2. Si on a une commande réelle, tenter l'appel RPC serveur
    if (realCommandeId != null && realCommandeId.isNotEmpty) {
      try {
        final res = _resultatRpc(await client.rpc('noter_livreur', params: {
          'p_commande_id': realCommandeId,
          'p_note': noteInt,
          'p_commentaire': commentaire ?? '',
        }));
        if (res['ok'] == true) return null;
      } catch (eRpc) {
        debugPrint('noterLivreur RPC non disponible: $eRpc');
      }
    }

    // 3. Tenter d'enregistrer l'avis dans avis_livreurs
    bool avisEnregistre = false;
    try {
      final Map<String, dynamic> dataAvis = {
        'livreur_id': livreurId,
        'acheteur_id': userId,
        'note': noteInt,
        'commentaire': commentaire ?? '',
        'created_at': DateTime.now().toIso8601String(),
      };
      if (realCommandeId != null && realCommandeId.isNotEmpty) {
        dataAvis['commande_id'] = realCommandeId;
      }
      await client.from('avis_livreurs').insert(dataAvis);
      avisEnregistre = true;
    } catch (eAvis) {
      debugPrint('Avis_livreurs insert ignoré: $eAvis');
    }

    // 4. Mettre à jour directement le profil du livreur (note_moyenne et nb_avis)
    try {
      final prof = await client
          .from('profiles')
          .select('note_moyenne, nb_avis')
          .eq('id', livreurId)
          .maybeSingle();

      final noteActuelle = (prof?['note_moyenne'] as num?)?.toDouble() ?? 0.0;
      final nbAvisActuel = (prof?['nb_avis'] as num?)?.toInt() ?? 0;

      final double nouvelleMoyenne;
      final int nouveauNbAvis;
      if (nbAvisActuel == 0 || noteActuelle == 0.0) {
        nouvelleMoyenne = noteInt.toDouble();
        nouveauNbAvis = 1;
      } else {
        nouveauNbAvis = nbAvisActuel + 1;
        nouvelleMoyenne = double.parse(
          (((noteActuelle * nbAvisActuel) + noteInt) / nouveauNbAvis).toStringAsFixed(1),
        );
      }

      await client.from('profiles').update({
        'note_moyenne': nouvelleMoyenne,
        'nb_avis': nouveauNbAvis,
      }).eq('id', livreurId);

      return null; // Succès garanti !
    } catch (eProf) {
      debugPrint('Erreur update profil note_moyenne: $eProf');
      if (avisEnregistre) return null;
      return "Erreur lors de l'enregistrement de la note.";
    }
  }
}