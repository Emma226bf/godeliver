import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '../../services/supabase_service.dart';
import '../../services/godeliver_state.dart';
import '../../services/app_settings.dart';
import '../../l10n/translations.dart';
import '../../theme/app_theme.dart';
import '../../widgets/language_theme_settings_widget.dart';
import '../page_connexion/login_screen.dart';
import '../page_connexion/register_screen.dart';
import 'home_vendeur_screen.dart';
import '../page_acheteur/home_acheteur_screen.dart';
import '../page_livreur/home_livreur_screen.dart';
import 'interface_vendeur_screen.dart';
import 'commandes_vendeur_screen.dart';
import '../transfert_argent_screen.dart';
import '../historique_paiements_screen.dart';
import 'parametres_boutique_screen.dart';
import 'methodes_retrait_screen.dart';
import '../centre_aide_screen.dart';
import '../chat_screen.dart';

class ProfilVendeurScreen extends StatefulWidget {
  const ProfilVendeurScreen({super.key});
  @override
  State<ProfilVendeurScreen> createState() => _ProfilVendeurScreenState();
}

class _ProfilVendeurScreenState extends State<ProfilVendeurScreen> {
  bool _notificationsEnabled = true;
  bool _isGuest = false;

  static const Color _primaryColor = Color(0xFF2196F3);
  static const Color _accentColor  = Color(0xFF00BFA5);

  Map<String, dynamic>? _profileData;
  String? _email;
  bool _isLoadingProfile = true;
  bool _isUploadingAvatar = false;
  bool _isUploadingCover  = false;
  String? _coverImageBase64;

  // ── Statistiques boutique (chargées depuis la base) ──
  int _produitsCount = 0;
  int _ventesCount = 0;
  double _walletBalance = 0.0;

  // ── Multi-comptes (acheteur / vendeur / livreur) ──
  List<String> _activeRoles = ['vendeur'];
  bool get _hasMultipleAccounts => _activeRoles.length > 1;

  RealtimeChannel? _profileChannel;

  late TextEditingController _nomController;
  late TextEditingController _telephoneController;
  late TextEditingController _emailController;
  late TextEditingController _adresseController;
  late TextEditingController _nomBoutiqueController;
  late TextEditingController _searchController;
  String _searchQuery = '';

  Timer? _autoSaveDebounce;
  bool _isSaving = false;
  Map<String, dynamic> _lastSavedData = {};

  // ── Helpers thème ──────────────────────────────────────────
  bool get _isDark    => appSettings.isDark;
  Color get _bg       => AppTheme.bgColor(_isDark);
  Color get _card     => AppTheme.cardColor(_isDark);
  Color get _textP    => AppTheme.textPrimary(_isDark);
  Color get _textS    => AppTheme.textSecondary(_isDark);
  Color get _secBg    => AppTheme.sectionBg(_isDark);
  Color get _border   => AppTheme.borderColor(_isDark);

  @override
  void initState() {
    super.initState();
    _checkAuthAndLoad();
    appSettings.addListener(_refresh);

    final currentUser = Supabase.instance.client.auth.currentUser;
    _isGuest = currentUser == null;

    _nomController         = TextEditingController();
    _telephoneController   = TextEditingController();
    _emailController       = TextEditingController();
    _adresseController     = TextEditingController();
    _nomBoutiqueController = TextEditingController();
    _searchController      = TextEditingController();

    _nomController.addListener(_scheduleAutoSave);
    _telephoneController.addListener(_scheduleAutoSave);
    _adresseController.addListener(_scheduleAutoSave);
    _nomBoutiqueController.addListener(_scheduleAutoSave);

    _loadProfile();
    _subscribeToProfileChanges();
  }

  void _subscribeToProfileChanges() {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId != null) {
      _profileChannel = SupabaseService.client
          .channel('profile_vendeur_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'profiles',
            filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq, column: 'id', value: userId),
            callback: (payload) {
              if (mounted) setState(() => _profileData = payload.newRecord);
            },
          )
          .subscribe();
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _autoSaveDebounce?.cancel();
    _profileChannel?.unsubscribe();
    appSettings.removeListener(_refresh);
    _nomController.dispose();
    _telephoneController.dispose();
    _emailController.dispose();
    _adresseController.dispose();
    _nomBoutiqueController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkAuthAndLoad() async {
    final user = SupabaseService.client.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() { _isGuest = true; _isLoadingProfile = false; });
      return;
    }
    await _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile     = await SupabaseService.getProfile();
      final user        = SupabaseService.client.auth.currentUser;
      final activeRoles = await SupabaseService.getActiveRoles();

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
          _profileData      = profile;
          _email            = user?.email;
          _isLoadingProfile = false;
          _isGuest          = false;
          _activeRoles      = activeRoles;
          _produitsCount    = produitsCount;
          _ventesCount      = ventesCount;
          _walletBalance    = walletBalance;

          _nomController.text        = '${profile?['first_name'] ?? ''} ${profile?['last_name'] ?? ''}'.trim();
          _telephoneController.text  = profile?['phone']     ?? '';
          _emailController.text      = _email                ?? '';
          _adresseController.text    = profile?['city']      ?? '';
          _nomBoutiqueController.text = profile?['shop_name'] ?? '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingProfile = false);
    }
  }

  void _scheduleAutoSave() {
    _autoSaveDebounce?.cancel();
    _autoSaveDebounce = Timer(const Duration(seconds: 2), _autoSaveProfile);
  }

  Future<void> _autoSaveProfile() async {
    if (_isSaving || _isGuest) return;
    try {
      final parts = _nomController.text.trim().split(' ');
      final newData = {
        'first_name': parts.first,
        'last_name': parts.skip(1).join(' '),
        'phone': _telephoneController.text,
        'city': _adresseController.text,
        'shop_name': _nomBoutiqueController.text,
      };
      if (newData == _lastSavedData) return;
      setState(() => _isSaving = true);
      await SupabaseService.updateProfile(newData);
      _lastSavedData = newData;
      if (mounted) setState(() => _isSaving = false);
    } catch (e) {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickAndUploadAvatar() async {
    if (_isGuest) return;
    final picker     = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _isUploadingAvatar = true);
      try {
        final bytes = await pickedFile.readAsBytes();
        final url   = await SupabaseService.uploadImage(pickedFile, 'avatars',
            'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await SupabaseService.updateProfile({'avatar_url': url});
        await goDeliverState.saveProfileToPrefs(avatarBase64: base64Encode(bytes));
        if (mounted) setState(() { _profileData ??= {}; _profileData!['avatar_url'] = url; });
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${T.error}: $e')));
      } finally {
        if (mounted) setState(() => _isUploadingAvatar = false);
      }
    }
  }

  Future<void> _pickAndUploadCover() async {
    if (_isGuest) return;
    final picker     = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _isUploadingCover = true);
      try {
        final bytes        = await pickedFile.readAsBytes();
        final base64String = base64Encode(bytes);
        if (mounted) setState(() => _coverImageBase64 = base64String);
        await SupabaseService.updateProfile({'cover_url': base64String});
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${T.error}: $e')));
      } finally {
        if (mounted) setState(() => _isUploadingCover = false);
      }
    }
  }

  Future<void> _editSlogan() async {
    final ctrl = TextEditingController(text: _profileData?['slogan'] ?? '');
    final newSlogan = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _card,
        title: Text(T.slogan, style: TextStyle(color: _textP)),
        content: TextField(
          controller: ctrl,
          style: TextStyle(color: _textP),
          decoration: InputDecoration(
            hintText: T.slogan,
            hintStyle: TextStyle(color: _textS),
            filled: true,
            fillColor: AppTheme.inputFill(_isDark),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: _border),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(T.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(context, ctrl.text), child: Text(T.save)),
        ],
      ),
    );
    if (newSlogan != null) {
      try {
        await SupabaseService.updateProfile({'slogan': newSlogan.trim()});
        if (mounted) {
          setState(() {
            _profileData ??= {};
            _profileData!['slogan'] = newSlogan.trim();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Slogan mis à jour avec succès')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('${T.error}: $e')));
        }
      }
    }
  }

  // ─── Drawer ─────────────────────────────────────────────────────────────
  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: _bg,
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
                  _isGuest ? 'Invité' : (_profileData?['shop_name'] ?? 'Boutique Sahel'),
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
          Divider(color: _border),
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
                      label: Text(T.signUp),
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
                      label: Text(T.logout),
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
        style: TextStyle(
          fontSize: 14,
          color: _textP,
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
        backgroundColor: _card,
        title: Text('Rechercher dans le profil', style: TextStyle(color: _textP)),
        content: TextField(
          controller: _searchController,
          style: TextStyle(color: _textP),
          decoration: InputDecoration(
            hintText: 'Rechercher une section...',
            hintStyle: TextStyle(color: _textS),
            prefixIcon: Icon(Icons.search, color: _textS),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onChanged: (value) {
            setState(() => _searchQuery = value.toLowerCase());
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(T.cancel, style: TextStyle(color: _textS)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _handleSearch();
            },
            style: ElevatedButton.styleFrom(backgroundColor: _primaryColor),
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
  }

  // ── Changer compte ────────────────────────────────────────
  void _ouvrirChangerCompte() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Container(
            color: _card,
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
                      color: _textS.withOpacity(0.3),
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
                    Text(T.myAccounts, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textP)),
                  ],
                ),
                const SizedBox(height: 6),
                Text('${_activeRoles.length} ${T.multiAccountsActive}', style: TextStyle(fontSize: 13, color: _textS)),
                const SizedBox(height: 20),
                if (_activeRoles.contains('acheteur'))
                  _ligneCompte(
                    icone: Icons.shopping_bag_outlined,
                    label: T.buyer,
                    description: T.browseProducts,
                    actif: false,
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeAcheteurScreen()));
                    },
                  ),
                if (_activeRoles.contains('livreur'))
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: _ligneCompte(
                      icone: Icons.delivery_dining,
                      label: T.driver,
                      description: T.deliveries,
                      actif: false,
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeLivreurScreen()));
                      },
                    ),
                  ),
                if (_activeRoles.contains('vendeur'))
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: _ligneCompte(
                      icone: Icons.store_outlined,
                      label: T.seller,
                      description: T.manageShop,
                      actif: true,
                      onTap: () => Navigator.pop(sheetCtx),
                    ),
                  ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: _primaryColor.withOpacity(0.06), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 16, color: _primaryColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          T.activateMoreAccounts,
                          style: TextStyle(fontSize: 11.5, color: _primaryColor.withOpacity(0.9)),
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
          color: actif ? _primaryColor.withOpacity(0.08) : _secBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: actif ? _primaryColor : _border, width: actif ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: actif ? _primaryColor.withOpacity(0.15) : _border.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icone, color: actif ? _primaryColor : _textS, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: actif ? _primaryColor : _textP)),
                  Text(description, style: TextStyle(fontSize: 12, color: _textS)),
                ],
              ),
            ),
            if (actif)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: _primaryColor, borderRadius: BorderRadius.circular(10)),
                child: Text(T.active, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              )
            else
              Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _textS),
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
            const Icon(Icons.info_outline_rounded, color: Color(0xFF2196F3), size: 22),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Inscrivez-vous pour modifier votre profil et accéder à toutes les fonctionnalités.',
                style: TextStyle(fontSize: 13, color: Color(0xFF1565C0), height: 1.4),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RegisterScreen()),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF2196F3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  T.signUp,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────
  Widget _buildProfileHeader() {
    final nom = _isGuest
        ? (appSettings.isFrench ? 'Invité' : 'Guest')
        : '${_profileData?['first_name'] ?? ''} ${_profileData?['last_name'] ?? ''}'.trim();
    final slogan   = _profileData?['slogan'] as String? ?? T.slogan;
    final coverUrl = _profileData?['cover_url'] as String? ?? _coverImageBase64 ?? '';
    final avatarUrl = _profileData?['avatar_url'] as String? ?? '';
    final coverProvider = SupabaseService.safeImageProvider(coverUrl);
    final avatarProvider = SupabaseService.safeImageProvider(
        avatarUrl.isNotEmpty ? avatarUrl : goDeliverState.currentUserAvatarBase64);

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            ClipPath(
              clipper: _VendeurHeaderCurveClipper(),
              child: Container(
                height: 240,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: coverUrl.isEmpty
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF42A5F5), Color(0xFF2979FF), Color(0xFF1565C0)],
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
                    if (coverUrl.isEmpty)
                      Positioned(
                        top: -30,
                        right: -30,
                        child: Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                      ),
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
                            color: Colors.white.withOpacity(0.15),
                          ),
                          child: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 28),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 56,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Text(
                          T.myProfile,
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    if (_hasMultipleAccounts)
                      Positioned(
                        top: 52,
                        right: 16,
                        child: GestureDetector(
                          onTap: _ouvrirChangerCompte,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white.withOpacity(0.35)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.workspaces_outline, color: Colors.white, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  '${_activeRoles.length} ${T.change}',
                                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 160,
                      right: 20,
                      child: GestureDetector(
                        onTap: _pickAndUploadCover,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), shape: BoxShape.circle),
                          child: _isUploadingCover
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
                        border: Border.all(color: _card, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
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
                            : (goDeliverState.currentUserAvatarBase64 != null
                                ? MemoryImage(base64Decode(goDeliverState.currentUserAvatarBase64!))
                                : null),
                        child: (avatarUrl.isEmpty && goDeliverState.currentUserAvatarBase64 == null)
                            ? const Icon(Icons.store, size: 60, color: Color(0xFF90CAF9))
                            : null,
                      ),
                    ),
                    Positioned(
                      bottom: 4,
                      right: 4,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF2979FF),
                          border: Border.all(color: _card, width: 2),
                        ),
                        child: _isUploadingAvatar
                            ? const Padding(
                                padding: EdgeInsets.all(7),
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.camera_alt, color: Colors.white, size: 17),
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
          CircularProgressIndicator(color: _textS)
        else ...[
          Text(
            nom.isEmpty ? (appSettings.isFrench ? 'Vendeur' : 'Seller') : nom,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _textP),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(slogan, style: TextStyle(fontSize: 14, color: _textS)),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: _editSlogan,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.edit, size: 14, color: _textS),
                ),
              ),
            ],
          ),
          if (_isGuest) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF2979FF), Color(0xFF00BFA5)]),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  T.signUp,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
    return Column(children: [
      Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
        ClipPath(
          clipper: _VendeurHeaderCurveClipper(),
          child: Container(
            height: 240, width: double.infinity,
            decoration: BoxDecoration(
              gradient: coverProvider == null ? const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color(0xFF42A5F5), Color(0xFF2979FF), Color(0xFF1565C0)],
                  stops: [0.0, 0.5, 1.0]) : null,
              image: coverProvider != null ? DecorationImage(
                  image: coverProvider,
                  fit: BoxFit.cover) : null),
            child: Stack(children: [
              if (coverProvider == null)
                Positioned(top: -30, right: -30,
                  child: Container(width: 160, height: 160,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.1)))),
              Positioned(top: 50, left: 16,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(width: 40, height: 40,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.15)),
                    child: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 28)))),
              Positioned(top: 56, left: 0, right: 0,
                child: Center(child: Text(T.myProfile,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)))),
              if (_hasMultipleAccounts)
                Positioned(top: 52, right: 16,
                  child: GestureDetector(
                    onTap: _ouvrirChangerCompte,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.35))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.workspaces_outline, color: Colors.white, size: 16),
                        const SizedBox(width: 6),
                        Text('${_activeRoles.length} ${T.change}',
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                      ])))),
              Positioned(top: 160, right: 20,
                child: GestureDetector(
                  onTap: _pickAndUploadCover,
                  child: Container(padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), shape: BoxShape.circle),
                    child: _isUploadingCover
                        ? const SizedBox(width: 14, height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.camera_alt, color: Colors.white, size: 14)))),
            ])),
        ),
        Positioned(bottom: -55,
          child: GestureDetector(
            onTap: _pickAndUploadAvatar,
            child: Stack(children: [
              Container(width: 120, height: 120,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    border: Border.all(color: _card, width: 4),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4))]),
                child: CircleAvatar(
                  radius: 56, backgroundColor: const Color(0xFFD6ECFF),
                  backgroundImage: avatarProvider,
                  child: avatarProvider == null
                      ? const Icon(Icons.store, size: 60, color: Color(0xFF90CAF9)) : null)),
              Positioned(bottom: 4, right: 4,
                child: Container(width: 34, height: 34,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF2979FF),
                      border: Border.all(color: _card, width: 2)),
                  child: _isUploadingAvatar
                      ? const Padding(padding: EdgeInsets.all(7),
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.camera_alt, color: Colors.white, size: 17))),
            ]))),
      ]),

      const SizedBox(height: 65),

      if (_isLoadingProfile)
        CircularProgressIndicator(color: _textS)
      else ...[
        Text(nom.isEmpty ? (appSettings.isFrench ? 'Vendeur' : 'Seller') : nom,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _textP)),
        const SizedBox(height: 4),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(slogan, style: TextStyle(fontSize: 14, color: _textS)),
          const SizedBox(width: 4),
          GestureDetector(onTap: _editSlogan,
              child: Padding(padding: const EdgeInsets.all(4),
                  child: Icon(Icons.edit, size: 14, color: _textS))),
        ]),
        if (_isGuest) ...[
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF2979FF), Color(0xFF00BFA5)]),
                borderRadius: BorderRadius.circular(24)),
              child: Text(T.signUp, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)))),
        ],
      ],
    );
  }

  // ── Stats ─────────────────────────────────────────────────
  Widget _buildStatsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem('$_produitsCount', T.products, Icons.inventory_rounded),
            Container(height: 30, width: 1, color: _border),
            _buildStatItem('$_ventesCount', T.sales, Icons.shopping_bag_rounded),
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
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textP)),
        Text(label, style: TextStyle(fontSize: 12, color: _textS)),
      ],
    );
  }

  // ── Menu section ──────────────────────────────────────────
  Widget _buildMenuSection({required String title, required List<Widget> items}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _textP)),
          ),
          Container(
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _border),
            ),
            child: Column(children: items),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({required IconData icon, required String label, Widget? trailing, VoidCallback? onTap}) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: _secBg, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 20, color: _primaryColor),
      ),
      title: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _textP)),
      trailing: trailing ?? Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _textS),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }

  // ── Build ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      drawer: _buildDrawer(),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 30),

            if (_isGuest) ...[
              _buildGuestBanner(),
              const SizedBox(height: 16),
            ],

            _buildStatsSection(),
            const SizedBox(height: 24),

            _buildMenuSection(
              title: T.myShop,
              items: [
                _buildMenuItem(
                  icon: Icons.storefront_rounded,
                  label: T.shopSettings,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ParametresBoutiqueScreen()),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.inventory_2_outlined,
                  label: T.manageProducts,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const InterfaceVendeurScreen()),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.analytics_outlined,
                  label: T.salesReports,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CommandesVendeurScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildMenuSection(
              title: T.accountAndPayments,
              items: [
                _buildMenuItem(
                  icon: Icons.account_balance_wallet_outlined,
                  label: T.wallet,
                  trailing: Text(
                    '${_walletBalance.toStringAsFixed(0)} FCFA',
                    style: const TextStyle(color: _primaryColor, fontWeight: FontWeight.bold),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TransfertArgentScreen()),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.payments_outlined,
                  label: T.transactionHistory,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HistoriquePaiementsScreen()),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.credit_card_rounded,
                  label: T.withdrawMethods,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MethodesRetraitScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildMenuSection(
              title: T.settings,
              items: [
                _buildMenuItem(
                  icon: Icons.notifications_none_rounded,
                  label: T.notifications,
                  trailing: Switch.adaptive(
                    value: _notificationsEnabled,
                    activeColor: _accentColor,
                    onChanged: (val) => setState(() => _notificationsEnabled = val),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.help_outline_rounded,
                  label: T.helpCenter,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CentreAideScreen()),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.headset_mic_outlined,
                  label: T.contactSupport,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ChatScreen(
                        nomInterlocuteur: 'Support GoDeliver',
                        interlocuteurDisponible: true,
                        isSupportChat: true,
                        roleInterlocuteur: 'Admin',
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            const LanguageThemeSettingsWidget(),
            const SizedBox(height: 16),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                child: _isGuest
                    ? ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RegisterScreen()),
                        ),
                        icon: const Icon(Icons.person_add_rounded, color: Colors.white),
                        label: Text(
                          T.signUp,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2196F3),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      )
                    : TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                            (route) => false,
                          );
                        },
                        icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                        label: Text(
                          T.logout,
                          style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.redAccent.withOpacity(0.2)),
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
}

class _VendeurHeaderCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 50);
    path.quadraticBezierTo(size.width * 0.25, size.height, size.width * 0.5, size.height - 30);
    path.quadraticBezierTo(size.width * 0.75, size.height - 60, size.width, size.height - 40);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
