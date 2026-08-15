import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../page_connexion/login_screen.dart';
import 'home_vendeur_screen.dart';
import '../page_acheteur/home_acheteur_screen.dart';
import '../page_livreur/home_livreur_screen.dart';
import 'interface_vendeur_screen.dart';
import '../page_livreur/liste_livreurs_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '../../services/supabase_service.dart';
import '../../services/godeliver_state.dart';
import 'commandes_vendeur_screen.dart';
import '../transfert_argent_screen.dart';
import '../historique_paiements_screen.dart';
import '../en_construction_screen.dart';
import 'parametres_boutique_screen.dart';
import 'methodes_retrait_screen.dart';
import '../centre_aide_screen.dart';
import '../page_connexion/register_screen.dart';
bool checkAuthOrRedirect(BuildContext context) {
  final user = Supabase.instance.client.auth.currentUser;
  if (user != null) return true;

  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline_rounded,
              color: Color(0xFF2196F3), size: 36),
          const SizedBox(height: 16),
          const Text('Fonctionnalité réservée',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Créez un compte pour accéder à cette fonctionnalité.',
              textAlign: TextAlign.center),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen()));
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  foregroundColor: Colors.white),
              child: const Text("S'inscrire maintenant"),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Plus tard'),
          ),
        ],
      ),
    ),
  );
  return false;
}
class ProfilVendeurScreen extends StatefulWidget {
  const ProfilVendeurScreen({super.key});

  @override
  State<ProfilVendeurScreen> createState() => _ProfilVendeurScreenState();
}

class _ProfilVendeurScreenState extends State<ProfilVendeurScreen> {
  // Indicates whether the user is a guest (not logged in)
  bool _isGuest = true;
  bool _notificationsEnabled = true;
  String _selectedLanguage = 'Français';
  String _searchQuery = '';
  TextEditingController _searchController = TextEditingController();

  static const Color _primaryColor = Color(0xFF2196F3);
  static const Color _accentColor = Color(0xFF00BFA5);
  static const Color _backgroundColor = Color(0xFFF4F7FB);
  static const Color _cardColor = Colors.white;
  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textGrey = Color(0xFF6B7280);

  Map<String, dynamic>? _profileData;
  String? _email;
  bool _isLoadingProfile = true;
  bool _isUploadingAvatar = false;
  bool _isUploadingCover = false;
  String? _coverImageBase64;

  // ── Statistiques boutique (chargées depuis la base) ──
  int _produitsCount = 0;
  int _ventesCount = 0;
  double _walletBalance = 0.0;

  // ── Multi-comptes (acheteur / vendeur / livreur) ──
  // Le badge et le menu de changement de compte ne s'affichent QUE si
  // l'utilisateur possède réellement plus d'un rôle actif. Un vendeur
  // qui n'a jamais créé de compte livreur ne doit pas voir d'option de
  // changement trompeuse — voir SupabaseService.getActiveRoles().
  List<String> _activeRoles = ['vendeur'];
  bool get _hasMultipleAccounts => _activeRoles.length > 1;

  // Realtime subscription
  RealtimeChannel? _profileChannel;

  // ── Contrôleurs pour la modification ──
  late TextEditingController _nomController;
  late TextEditingController _telephoneController;
  late TextEditingController _emailController;
  late TextEditingController _adresseController;
  late TextEditingController _nomBoutiqueController;

  // ── Auto-sauvegarde avec debounce ──
  Timer? _autoSaveDebounce;
  static const Duration _autoSaveDuration = Duration(seconds: 2);
  bool _isSaving = false;
  Map<String, dynamic> _lastSavedData = {};

  @override
  void initState() {
    super.initState();

    // ⚠️ Doit être défini AVANT _loadProfile() sinon _isGuest=true bloque le chargement
    final currentUser = Supabase.instance.client.auth.currentUser;
    _isGuest = currentUser == null;

    _nomController = TextEditingController(text: '');
    _telephoneController = TextEditingController(text: '');
    _emailController = TextEditingController(text: '');
    _adresseController = TextEditingController(text: '');
    _nomBoutiqueController = TextEditingController(text: '');

    _nomController.addListener(_scheduleAutoSave);
    _telephoneController.addListener(_scheduleAutoSave);
    _adresseController.addListener(_scheduleAutoSave);
    _nomBoutiqueController.addListener(_scheduleAutoSave);

    _loadProfile();
    _subscribeToProfileChanges();
  }

  void _subscribeToProfileChanges() {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    _profileChannel = SupabaseService.client
        .channel('public:profiles:id=eq.$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'profiles',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: userId,
          ),
          callback: (payload) {
            if (mounted) {
              setState(() {
                _profileData = payload.newRecord;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Text('Profil mis à jour automatiquement'),
                    ],
                  ),
                  backgroundColor: Color(0xFF00BFA5),
                  duration: Duration(seconds: 2),
                ),
              );
            }
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    _autoSaveDebounce?.cancel();
    _profileChannel?.unsubscribe();
    _searchController.dispose();
    _nomController.dispose();
    _telephoneController.dispose();
    _emailController.dispose();
    _adresseController.dispose();
    _nomBoutiqueController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    if (_isGuest) {
      if (mounted) setState(() => _isLoadingProfile = false);
      return;
    }
    try {
      final profile = await SupabaseService.getProfile();
      final user = SupabaseService.client.auth.currentUser;
      // Chargement des rôles actifs en parallèle (acheteur est toujours
      // implicite, vendeur/livreur dépendent de l'existence d'une
      // boutique/d'un véhicule en base).
      final activeRoles = await SupabaseService.getActiveRoles();

      // Charger les statistiques réelles de la boutique et le solde
      int produitsCount = 0;
      int ventesCount = 0;
      double walletBalance = 0.0;
      try {
        final shop = await SupabaseService.getSellerShopDetails();
        if (shop != null) {
          final shopId = shop['id']?.toString() ?? '';
          if (shopId.isNotEmpty) {
            final results = await Future.wait([
              SupabaseService.fetchProductsByShopId(shopId),
              SupabaseService.fetchOrdersByShopId(shopId),
            ]);
            produitsCount = results[0].length;
            ventesCount = results[1].length;
          }
        }
        walletBalance = await SupabaseService.getWalletBalance();
      } catch (e) {
        // En cas d'erreur, garder les valeurs à 0
      }

      if (mounted) {
        setState(() {
          _profileData = profile;
          _email = user?.email;
          _isLoadingProfile = false;
          _activeRoles = activeRoles;
          _produitsCount = produitsCount;
          _ventesCount = ventesCount;
          _walletBalance = walletBalance;

          _nomController.text =
              '${profile?['first_name'] ?? ''} ${profile?['last_name'] ?? ''}'.trim();
          _telephoneController.text = profile?['phone'] ?? '';
          _emailController.text = _email ?? '';
          _adresseController.text = profile?['city'] ?? '';
          _nomBoutiqueController.text = profile?['shop_name'] ?? '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingProfile = false);
    }
  }

  void _scheduleAutoSave() {
    _autoSaveDebounce?.cancel();
    _autoSaveDebounce = Timer(_autoSaveDuration, _autoSaveProfile);
  }

  Future<void> _autoSaveProfile() async {
    if (_isSaving) return;

    try {
      final parts = _nomController.text.trim().split(' ');
      final firstName = parts.first;
      final lastName = parts.skip(1).join(' ');

      final newData = {
        'first_name': firstName,
        'last_name': lastName,
        'phone': _telephoneController.text,
        'city': _adresseController.text,
        'shop_name': _nomBoutiqueController.text,
      };

      if (newData == _lastSavedData) {
        return;
      }

      setState(() => _isSaving = true);
      await SupabaseService.updateProfile(newData);
      _lastSavedData = newData;

      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Profil mis à jour automatiquement'),
            backgroundColor: Color(0xFF00BFA5),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur auto-sauvegarde: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _pickAndUploadAvatar() async {
    // Bloquer si invité
    if (!checkAuthOrRedirect(context)) return;

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() => _isUploadingAvatar = true);
      try {
        final bytes = await pickedFile.readAsBytes();
        final base64String = base64Encode(bytes);
        final url = await SupabaseService.uploadImage(
          pickedFile,
          'avatars',
          'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        await SupabaseService.updateProfile({'avatar_url': url});
        await goDeliverState.saveProfileToPrefs(avatarBase64: base64String);
        setState(() {
          _profileData ??= {};
          _profileData!['avatar_url'] = url;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo de profil mise à jour !')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Erreur: $e')));
        }
      } finally {
        if (mounted) setState(() => _isUploadingAvatar = false);
      }
    }
  }

  Future<void> _pickAndUploadCover() async {
    // Bloquer si invité
    if (!checkAuthOrRedirect(context)) return;

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() => _isUploadingCover = true);
      try {
        final bytes = await pickedFile.readAsBytes();
        final base64String = base64Encode(bytes);
        setState(() => _coverImageBase64 = base64String);
        await SupabaseService.updateProfile({'cover_url': base64String});
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo de couverture mise à jour !')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Erreur: $e')));
        }
      } finally {
        if (mounted) setState(() => _isUploadingCover = false);
      }
    }
  }

  Future<void> _editSlogan() async {
    // Bloquer si invité
    if (!checkAuthOrRedirect(context)) return;

    final TextEditingController sloganController =
        TextEditingController(text: _profileData?['slogan'] ?? '');
    final newSlogan = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier le slogan'),
        content: TextField(
          controller: sloganController,
          decoration:
              const InputDecoration(hintText: 'Votre nouveau slogan'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, sloganController.text),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (newSlogan != null) {
      try {
        await SupabaseService.updateProfile({'slogan': newSlogan.trim()});
        setState(() {
          if (_profileData != null) {
            _profileData!['slogan'] = newSlogan.trim();
          } else {
            _profileData = {'slogan': newSlogan.trim()};
          }
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Slogan mis à jour avec succès')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Erreur: $e')));
        }
      }
    }
  }

  // ─── Drawer ─────────────────────────────────────────────────────────────
  Widget _buildDrawer() {
    return Drawer(
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_primaryColor, Color(0xFF1976D2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    image: _profileData?['avatar_url'] != null
                        ? DecorationImage(
                            image: NetworkImage(_profileData!['avatar_url']),
                            fit: BoxFit.cover,
                          )
                        : (goDeliverState.currentUserAvatarBase64 != null
                              ? DecorationImage(
                                  image: MemoryImage(
                                    base64Decode(
                                        goDeliverState.currentUserAvatarBase64!),
                                  ),
                                  fit: BoxFit.cover,
                                )
                              : null),
                  ),
                  child: (_profileData?['avatar_url'] == null &&
                          goDeliverState.currentUserAvatarBase64 == null)
                      ? const Icon(Icons.store, color: Colors.white, size: 35)
                      : null,
                ),
                const SizedBox(height: 12),
                Text(
                  _isGuest ? 'Invité' : 'Boutique Sahel',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _isGuest
                      ? 'Connectez-vous pour accéder à plus'
                      : (_email ?? 'sahel.store@godeliver.com'),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _buildDrawerItem(
                  icon: Icons.home_rounded,
                  label: 'Accueil',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const HomeVendeurScreen()),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.storefront_rounded,
                  label: 'Paramètres boutique',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ParametresBoutiqueScreen()),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.inventory_2_outlined,
                  label: 'Gérer produits',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const InterfaceVendeurScreen()),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.shopping_cart_outlined,
                  label: 'Mes commandes',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const CommandesVendeurScreen()),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.analytics_outlined,
                  label: 'Rapports ventes',
                  onTap: () {
                    Navigator.pop(context);

                  },
                ),
                _buildDrawerItem(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Portefeuille',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const TransfertArgentScreen()),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.help_outline_rounded,
                  label: "Centre d'aide",
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const CentreAideScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
          Divider(color: Colors.grey.shade300),
          // Si invité : bouton S'inscrire, sinon Déconnexion
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: _isGuest
                  ? ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const RegisterScreen()),
                        );
                      },
                      icon: const Icon(Icons.person_add, size: 18),
                      label: const Text("S'inscrire"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2196F3),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    )
                  : ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen()),
                          (route) => false,
                        );
                      },
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Se déconnecter'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: _primaryColor, size: 22),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          color: _textDark,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rechercher dans le profil'),
        content: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Rechercher une section...',
            prefixIcon: const Icon(Icons.search),
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onChanged: (value) {
            setState(() => _searchQuery = value.toLowerCase());
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _handleSearch();
            },
            style:
                ElevatedButton.styleFrom(backgroundColor: _primaryColor),
            child: const Text(
              'Rechercher',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _handleSearch() {
    final query = _searchQuery.toLowerCase();
    final searchItems = {
      'boutique': () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const ParametresBoutiqueScreen())),
      'produits': () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const InterfaceVendeurScreen())),
      'commandes': () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const CommandesVendeurScreen())),
      'portefeuille': () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const TransfertArgentScreen())),
      'transactions': () => Navigator.push(context,
          MaterialPageRoute(
              builder: (_) => const HistoriquePaiementsScreen())),
      'retrait': () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const MethodesRetraitScreen())),
      'aide': () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const CentreAideScreen())),
    };

    for (var entry in searchItems.entries) {
      if (query.contains(entry.key)) {
        entry.value();
        _searchController.clear();
        return;
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Aucun résultat pour "$_searchQuery"'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  // ─── Bottom sheet : changer de compte ─────────────────────────
  // N'affiche QUE les rôles réellement actifs pour cet utilisateur,
  // dans un style "Mes comptes GoDeliver" cohérent avec les écrans
  // Profil Acheteur et Profil Livreur.
  void _ouvrirChangerCompte() {
    final infosParRole = <String, Map<String, dynamic>>{
      'acheteur': {
        'icone': Icons.shopping_bag_outlined,
        'label': 'Acheteur',
        'description': 'Parcourir et acheter des produits',
        'onTap': (BuildContext ctx) {
          Navigator.pop(ctx);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeAcheteurScreen()),
          );
        },
      },
      'livreur': {
        'icone': Icons.delivery_dining,
        'label': 'Livreur',
        'description': 'Effectuer des livraisons',
        'onTap': (BuildContext ctx) {
          Navigator.pop(ctx);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeLivreurScreen()),
          );
        },
      },
      'vendeur': {
        'icone': Icons.store_outlined,
        'label': 'Vendeur',
        'description': 'Gérer votre boutique',
        'onTap': (BuildContext ctx) => Navigator.pop(ctx),
      },
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF2196F3), Color(0xFF00BFA5)]),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.swap_horiz_rounded, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Mes comptes GoDeliver',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textDark),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${_activeRoles.length} comptes actifs sur cet appareil',
                  style: const TextStyle(fontSize: 13, color: _textGrey),
                ),
                const SizedBox(height: 20),
                for (final role in ['acheteur', 'livreur', 'vendeur'])
                  if (_activeRoles.contains(role))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ligneCompte(
                        icone: infosParRole[role]!['icone'] as IconData,
                        label: infosParRole[role]!['label'] as String,
                        description: infosParRole[role]!['description'] as String,
                        actif: role == 'vendeur',
                        onTap: () => (infosParRole[role]!['onTap'] as void Function(BuildContext))(sheetCtx),
                      ),
                    ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _primaryColor.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, size: 16, color: _primaryColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Activez plus de comptes en vous inscrivant comme livreur ou acheteur.',
                          style: TextStyle(fontSize: 11.5, color: _primaryColor.withValues(alpha: 0.9)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _ligneCompte({
    required IconData icone,
    required String label,
    required String description,
    required bool actif,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: actif
              ? _primaryColor.withValues(alpha: 0.08)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: actif ? _primaryColor : Colors.grey.shade200,
            width: actif ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: actif
                    ? _primaryColor.withValues(alpha: 0.15)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icone,
                  color: actif ? _primaryColor : Colors.grey, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: actif ? _primaryColor : _textDark)),
                  Text(description,
                      style:
                          const TextStyle(fontSize: 12, color: _textGrey)),
                ],
              ),
            ),
            if (actif)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _primaryColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('Actif',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
              )
            else
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: _textGrey),
          ],
        ),
      ),
    );
  }

  // ─── BUILD ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      drawer: _buildDrawer(),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 30),

            // ── Bannière invité ──
            if (_isGuest) _buildGuestBanner(),
            if (_isGuest) const SizedBox(height: 16),

            _buildStatsSection(),
            const SizedBox(height: 24),

            _buildMenuSection(
              title: 'Ma Boutique',
              items: [
                _buildMenuItem(
                  icon: Icons.storefront_rounded,
                  label: 'Paramètres boutique',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const ParametresBoutiqueScreen())),
                ),
                _buildMenuItem(
                  icon: Icons.inventory_2_outlined,
                  label: 'Gérer mes produits',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const InterfaceVendeurScreen())),
                ),
                _buildMenuItem(
                  icon: Icons.analytics_outlined,
                  label: 'Rapports de ventes',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const CommandesVendeurScreen())),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildMenuSection(
              title: 'Compte & Paiements',
              items: [
                _buildMenuItem(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Portefeuille',
                  trailing: Text(
                      '${_walletBalance.toStringAsFixed(0)} FCFA',
                      style: const TextStyle(
                          color: _primaryColor,
                          fontWeight: FontWeight.bold)),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const TransfertArgentScreen())),
                ),
                _buildMenuItem(
                  icon: Icons.payments_outlined,
                  label: 'Historique des transactions',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const HistoriquePaiementsScreen())),
                ),
                _buildMenuItem(
                  icon: Icons.credit_card_rounded,
                  label: 'Méthodes de retrait',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const MethodesRetraitScreen())),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildMenuSection(
              title: 'Préférences',
              items: [
                _buildMenuItem(
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifications',
                  trailing: Switch.adaptive(
                    value: _notificationsEnabled,
                    activeColor: _accentColor,
                    onChanged: (val) =>
                        setState(() => _notificationsEnabled = val),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.language_rounded,
                  label: 'Langue',
                  trailing: DropdownButton<String>(
                    value: _selectedLanguage,
                    underline: const SizedBox(),
                    items: ['Français', 'English']
                        .map((e) => DropdownMenuItem(
                            value: e,
                            child: Text(e,
                                style:
                                    const TextStyle(fontSize: 13))))
                        .toList(),
                    onChanged: (val) =>
                        setState(() => _selectedLanguage = val!),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.help_outline_rounded,
                  label: "Centre d'aide",
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const CentreAideScreen())),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ── Bouton bas : S'inscrire (invité) ou Se déconnecter (connecté) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                child: _isGuest
                    ? ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const RegisterScreen()),
                        ),
                        icon: const Icon(Icons.person_add_rounded,
                            color: Colors.white),
                        label: const Text("S'inscrire pour accéder à plus",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2196F3),
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      )
                    : TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen()),
                            (route) => false,
                          );
                        },
                        icon: const Icon(Icons.logout_rounded,
                            color: Colors.redAccent),
                        label: const Text('Se déconnecter',
                            style: TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w600)),
                        style: TextButton.styleFrom(
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                                color: Colors.redAccent
                                    .withValues(alpha: 0.2)),
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  /// Bannière informant l'invité qu'il doit s'inscrire
  Widget _buildGuestBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFE3F2FD),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF90CAF9)),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded,
                color: Color(0xFF2196F3), size: 22),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Inscrivez-vous pour modifier votre profil et accéder à toutes les fonctionnalités.',
                style: TextStyle(
                    fontSize: 13, color: Color(0xFF1565C0), height: 1.4),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RegisterScreen()),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF2196F3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text("S'inscrire",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    String nom = _isGuest ? 'Invité' : 'Boutique Sahel';
    if (!_isGuest && _profileData != null) {
      final prenom = _profileData!['first_name'] ?? '';
      final nomFamille = _profileData!['last_name'] ?? '';
      nom = '$prenom $nomFamille'.trim();
    } else if (!_isGuest && goDeliverState.currentUserFullName != null) {
      nom = ' ${goDeliverState.currentUserFullName}';
    }
    String avatarUrl = _profileData?['avatar_url'] ?? '';
    String coverUrl =
        _profileData?['cover_url'] ?? _coverImageBase64 ?? '';
    String slogan =
        _isGuest ? 'Créez un compte pour personnaliser' : (_profileData?['slogan'] ?? 'Slogan');

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            ClipPath(
              clipper: _VendeurHeaderCurveClipper(),
              child: GestureDetector(
                onTap: _pickAndUploadCover,
                child: Container(
                  height: 240,
                  width: double.infinity,
                  decoration: BoxDecoration(
                  gradient: coverUrl.isEmpty
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF42A5F5),
                            Color(0xFF2979FF),
                            Color(0xFF1565C0),
                          ],
                          stops: [0.0, 0.5, 1.0],
                        )
                      : null,
                  image: coverUrl.isNotEmpty
                      ? DecorationImage(
                          image: coverUrl.startsWith('http')
                              ? NetworkImage(coverUrl) as ImageProvider
                              : MemoryImage(base64Decode(coverUrl)),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: Stack(
                  children: [
                    if (coverUrl.isEmpty) ...[
                      Positioned(
                        top: -30,
                        right: -30,
                        child: Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 20,
                        left: -20,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                    ],
                    Positioned(
                      top: 50,
                      left: 16,
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
                          child: const Icon(Icons.chevron_left_rounded,
                              color: Colors.white, size: 28),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 50,
                      left: 66,
                      child: Builder(
                        builder: (context) => GestureDetector(
                          onTap: () =>
                              Scaffold.of(context).openDrawer(),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                            child: const Icon(Icons.menu_rounded,
                                color: Colors.white, size: 22),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 56,
                      left: 0,
                      right: 0,
                      child: const Center(
                        child: Text(
                          'Mon Profil',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    // ── Badge "Multi-comptes" — visible UNIQUEMENT
                    // si plusieurs rôles sont réellement actifs ──
                    if (_hasMultipleAccounts)
                      Positioned(
                        top: 52,
                        right: 16,
                        child: GestureDetector(
                          onTap: _ouvrirChangerCompte,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.workspaces_outline,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${_activeRoles.length} comptes',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (!_isGuest)
                      Positioned(
                        bottom: 60,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.4),
                          ),
                          child: _isUploadingCover
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 20,
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ),
            // Avatar — clic bloqué si invité
            Positioned(
              bottom: -55,
              child: GestureDetector(
                onTap: _pickAndUploadAvatar,
                child: Stack(
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 56,
                        backgroundColor: const Color(0xFFD6ECFF),
                        backgroundImage: avatarUrl.isNotEmpty
                            ? NetworkImage(avatarUrl) as ImageProvider
                            : (goDeliverState.currentUserAvatarBase64 !=
                                      null
                                  ? MemoryImage(base64Decode(
                                      goDeliverState
                                          .currentUserAvatarBase64!))
                                  : null),
                        child: (avatarUrl.isEmpty &&
                                goDeliverState.currentUserAvatarBase64 ==
                                    null)
                            ? Icon(
                                _isGuest
                                    ? Icons.person_outline
                                    : Icons.store,
                                size: 60,
                                color: const Color(0xFF90CAF9),
                              )
                            : null,
                      ),
                    ),
                    // Icône caméra — masquée si invité
                    if (!_isGuest)
                      Positioned(
                        bottom: 4,
                        right: 4,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF2979FF),
                            border:
                                Border.all(color: Colors.white, width: 2),
                          ),
                          child: _isUploadingAvatar
                              ? const Padding(
                                  padding: EdgeInsets.all(7.0),
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white))
                              : const Icon(Icons.camera_alt,
                                  color: Colors.white, size: 17),
                        ),
                      ),
                    // Cadenas si invité
                    if (_isGuest)
                      Positioned(
                        bottom: 4,
                        right: 4,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.grey.shade400,
                            border:
                                Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.lock_outline,
                              color: Colors.white, size: 17),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 65),
        if (_isLoadingProfile)
          const CircularProgressIndicator()
        else
          Column(
            children: [
              Text(
                nom,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: _isGuest ? null : _editSlogan,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(slogan,
                        style: const TextStyle(
                            fontSize: 14, color: _textGrey)),
                    // Bouton modifier slogan — masqué si invité
                    if (!_isGuest) ...[
                      const SizedBox(width: 4),
                      const Padding(
                        padding: EdgeInsets.all(4.0),
                        child: Icon(Icons.edit,
                            size: 14, color: _textGrey),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildStatsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem('$_produitsCount', 'Produits', Icons.inventory_rounded),
            _buildVerticalDivider(),
            _buildStatItem('$_ventesCount', 'Ventes', Icons.shopping_bag_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: _accentColor, size: 20),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _textDark)),
        Text(label,
            style: const TextStyle(fontSize: 12, color: _textGrey)),
      ],
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
        height: 30, width: 1, color: Colors.grey.withValues(alpha: 0.2));
  }

  Widget _buildMenuSection(
      {required String title, required List<Widget> items}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text(title,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _textDark)),
          ),
          Container(
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(children: items),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _backgroundColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: _primaryColor),
      ),
      title: Text(label,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: _textDark)),
      trailing: trailing ??
          const Icon(Icons.arrow_forward_ios_rounded,
              size: 14, color: _textGrey),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}

class _VendeurHeaderCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 50);
    final firstControlPoint = Offset(size.width * 0.25, size.height);
    final firstEndPoint = Offset(size.width * 0.5, size.height - 30);
    path.quadraticBezierTo(firstControlPoint.dx, firstControlPoint.dy,
        firstEndPoint.dx, firstEndPoint.dy);
    final secondControlPoint = Offset(size.width * 0.75, size.height - 60);
    final secondEndPoint = Offset(size.width, size.height - 40);
    path.quadraticBezierTo(secondControlPoint.dx, secondControlPoint.dy,
        secondEndPoint.dx, secondEndPoint.dy);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
