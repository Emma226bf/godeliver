// ============================================================
//  COMMENT REDIRIGER DEPUIS LE LOGIN SELON LE admin_level
//  À coller dans votre fichier de connexion admin existant
// ============================================================
//
// Dans votre méthode de login (après vérification Supabase),
// faites ceci :
//
//   final user = SupabaseService.client.auth.currentUser;
//   if (user == null) return; // erreur auth
//
//   // 1. Récupérer le admin_level depuis la table "admins"
//   final adminRow = await SupabaseService.client
//       .from('admins')
//       .select('admin_level')
//       .eq('id', user.id)
//       .maybeSingle();
//
//   if (adminRow == null) {
//     // L'utilisateur n'est pas dans la table admins → refus
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('Accès refusé : compte non autorisé')),
//     );
//     return;
//   }
//
//   final String adminLevel = adminRow['admin_level'] ?? 'admin1';
//
//   // 2. Rediriger vers AdminDashboardScreen en passant le niveau
//   if (mounted) {
//     Navigator.of(context).pushReplacement(
//       MaterialPageRoute(
//         builder: (_) => AdminDashboardScreen(adminLevel: adminLevel),
//       ),
//     );
//   }
//
// ============================================================
//  NIVEAUX ET ACCÈS (cf. tableau blanc)
// ============================================================
//
//  admin1      → Tableau de bord, Boutiques, Inventaire,
//                Galerie Articles, Commandes,
//                Support, Paramètres
//
//  admin2      → tout admin1 +
//                Utilisateurs, Documents, Transactions
//
//  admin3      → tout admin2 +
//                Annonces Promo, Messages
//
//  super_admin → TOUT (y compris gestion des admins,
//                suivi du trafic — à implémenter)
//
// ============================================================
