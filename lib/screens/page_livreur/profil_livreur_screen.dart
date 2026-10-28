import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../page_connexion/login_screen.dart';
import '../page_acheteur/home_acheteur_screen.dart';
import '../page_vendeur/home_vendeur_screen.dart';
import '../chekete/stats_livreur_screen.dart';
import '../historique_paiements_screen.dart';
import '../transfert_argent_screen.dart';
import '../page_connexion/kyc_verification_screen.dart';
import '../chat_screen.dart';
import 'zone_livraison_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '../../services/supabase_service.dart';
import '../../services/godeliver_state.dart';
import '../../services/app_settings.dart';
import '../../l10n/translations.dart';
import '../../theme/app_theme.dart';
import '../../widgets/language_theme_settings_widget.dart';
import '../../utils/responsive_utils.dart';

class ProfilLivreurScreen extends StatefulWidget {
  const ProfilLivreurScreen({super.key});
  @override
  State<ProfilLivreurScreen> createState() => _ProfilLivreurScreenState();
}

class _ProfilLivreurScreenState extends State<ProfilLivreurScreen> {
  bool _notificationsEnabled = true;
  double _solde = 0.0;
  bool get _isAvailable => goDeliverState.isAvailable;
  String _periodeGains = 'Semaine';
  String _periodeStats = 'Semaine';

  final List<String> _mois = [
    'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
    'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
  ];
  final List<int> _tauxLivraisonParMois = [92, 90, 95, 93, 94, 91, 89, 90, 92, 94, 93, 92];
  final List<int> _distanceParMois = [480, 520, 610, 560, 570, 540, 500, 530, 590, 620, 600, 630];
  final Map<String, dynamic> _donneesStats = {
    'Jour': {'taux': 96, 'distance': 72, 'label': "Aujourd'hui"},
    'Semaine': {'taux': 92, 'distance': 320, 'label': 'Cette semaine'},
    'Mois': {'taux': 94, 'distance': 1280, 'label': 'Ce mois'},
    'Année': {'taux': 93, 'distance': 6720, 'label': 'Année en cours'},
  };

  final Map<String, List<Map<String, dynamic>>> _donneesGains = {
    'Semaine': [
      {'label': 'Lun', 'valeur': 2500}, {'label': 'Mar', 'valeur': 4000},
      {'label': 'Mer', 'valeur': 1500}, {'label': 'Jeu', 'valeur': 5000},
      {'label': 'Ven', 'valeur': 3500}, {'label': 'Sam', 'valeur': 6000},
      {'label': 'Dim', 'valeur': 2000},
    ],
    'Mois': [
      {'label': 'Jan', 'valeur': 55000}, {'label': 'Fév', 'valeur': 48000},
      {'label': 'Mar', 'valeur': 72000}, {'label': 'Avr', 'valeur': 63000},
      {'label': 'Mai', 'valeur': 85000}, {'label': 'Jun', 'valeur': 70000},
      {'label': 'Jul', 'valeur': 78000}, {'label': 'Aoû', 'valeur': 65000},
      {'label': 'Sep', 'valeur': 82000}, {'label': 'Oct', 'valeur': 90000},
      {'label': 'Nov', 'valeur': 75000}, {'label': 'Déc', 'valeur': 88000},
    ],
  };

  // ── Thème ──────────────────────────────────────────────────
  bool get _isDark  => appSettings.isDark;
  Color get _bg     => AppTheme.bgColor(_isDark);
  Color get _card   => AppTheme.cardColor(_isDark);
  Color get _textP  => AppTheme.textPrimary(_isDark);
  Color get _textS  => AppTheme.textSecondary(_isDark);
  Color get _secBg  => AppTheme.sectionBg(_isDark);
  Color get _border => AppTheme.borderColor(_isDark);

  int _totalLivraisons = 0;

  int get _nombreLivraisonsReel {
    final raw = _profileData?['total_missions'] ?? _profileData?['nombre_missions'];
    if (raw is num && raw > 0) return raw.toInt();
    return _totalLivraisons;
  }

  Map<String, dynamic> get _badgeNiveau {
    final int livraisons = _nombreLivraisonsReel;
    if (livraisons >= 100) {
      return {'label': T.expert, 'icon': Icons.military_tech,
        'couleur': const Color(0xFFFFD700), 'description': '100+ livraisons',
        'progression': 1.0, 'prochainNiveau': null, 'restant': 0};
    } else if (livraisons >= 50) {
      final double p = ((livraisons - 50) / 50.0).clamp(0.0, 1.0);
      return {'label': T.confirmed, 'icon': Icons.verified,
        'couleur': const Color(0xFF2979FF), 'description': '50+ livraisons',
        'progression': p, 'prochainNiveau': T.expert,
        'restant': 100 - livraisons};
    } else {
      final double p = (livraisons / 50.0).clamp(0.0, 1.0);
      return {'label': T.beginner, 'icon': Icons.star_outline,
        'couleur': const Color(0xFF43A047),
        'description': appSettings.isFrench ? 'Moins de 50 livraisons' : 'Less than 50 deliveries',
        'progression': p, 'prochainNiveau': T.confirmed,
        'restant': 50 - livraisons};
    }
  }

  Map<String, dynamic>? _profileData;
  bool _isLoadingProfile = true;
  bool _isUploadingAvatar = false;
  List<String> _activeRoles = ['livreur'];
  bool get _hasMultipleAccounts => _activeRoles.length > 1;
  RealtimeChannel? _profileChannel;

  late TextEditingController _nomController;
  late TextEditingController _telephoneController;
  late TextEditingController _emailController;
  late TextEditingController _adresseController;
  String _methodePaiement = 'Orange Money';
  Timer? _autoSaveDebounce;
  bool _isSaving = false;
  Map<String, dynamic> _lastSavedData = {};

  @override
  void initState() {
    super.initState();
    _loadProfile();
    goDeliverState.addListener(_refresh);
    appSettings.addListener(_refresh);

    _nomController       = TextEditingController();
    _telephoneController = TextEditingController();
    _emailController     = TextEditingController();
    _adresseController   = TextEditingController();

    _nomController.addListener(_scheduleAutoSave);
    _telephoneController.addListener(_scheduleAutoSave);
    _adresseController.addListener(_scheduleAutoSave);

    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId != null) {
      _profileChannel = SupabaseService.client
          .channel('profile_livreur_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public', table: 'profiles',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq, column: 'id', value: userId),
            callback: (payload) {
              if (mounted) setState(() {
                _profileData = payload.newRecord;
                final d = payload.newRecord;
                _nomController.text = '${d['first_name'] ?? ''} ${d['last_name'] ?? ''}'.trim();
                _telephoneController.text = d['phone'] ?? '';
                _adresseController.text = d['city'] ?? '';
                _methodePaiement = d['payment_method'] ?? 'Orange Money';
              });
            },
          ).subscribe();
    }
  }

  void _refresh() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    _autoSaveDebounce?.cancel();
    _profileChannel?.unsubscribe();
    goDeliverState.removeListener(_refresh);
    appSettings.removeListener(_refresh);
    _nomController.dispose();
    _telephoneController.dispose();
    _emailController.dispose();
    _adresseController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await SupabaseService.getProfile();
      final activeRoles = await SupabaseService.getActiveRoles();
      final walletBalance = await SupabaseService.getWalletBalance();
      final rawBalance = (profile?['wallet_balance'] as num?)?.toDouble() ?? 0.0;
      final bestBalance = rawBalance > walletBalance ? rawBalance : walletBalance;
      
      int count = 0;
      try {
        final hist = await SupabaseService.fetchHistoriqueLivreur(
          statusList: const ['termine', 'livre'],
        );
        count = hist.length;
      } catch (_) {}

      if (mounted) setState(() {
        _profileData = profile;
        _isLoadingProfile = false;
        _activeRoles = activeRoles;
        _solde = bestBalance;
        _totalLivraisons = count;
        _nomController.text = '${profile?['first_name'] ?? ''} ${profile?['last_name'] ?? ''}'.trim();
        _telephoneController.text = profile?['phone'] ?? '';
        _emailController.text = SupabaseService.client.auth.currentUser?.email ?? '';
        _adresseController.text = profile?['city'] ?? '';
        _methodePaiement = profile?['payment_method'] ?? 'Orange Money';
      });
    } catch (e) {
      if (mounted) setState(() => _isLoadingProfile = false);
    }
  }

  void _scheduleAutoSave() {
    _autoSaveDebounce?.cancel();
    _autoSaveDebounce = Timer(const Duration(seconds: 2), _autoSaveProfile);
  }

  Future<void> _autoSaveProfile() async {
    if (_isSaving) return;
    try {
      final parts = _nomController.text.trim().split(' ');
      final newData = {
        'first_name': parts.first, 'last_name': parts.skip(1).join(' '),
        'phone': _telephoneController.text, 'city': _adresseController.text,
        'payment_method': _methodePaiement,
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

  /// Avant : la photo restait seulement dans le téléphone (jamais envoyée).
  Future<void> _pickAndUploadAvatar() async {
    final pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 800, maxHeight: 800, imageQuality: 85);
    if (pickedFile == null) return;
    setState(() => _isUploadingAvatar = true);
    try {
      final url = await SupabaseService.changerPhotoProfil(pickedFile, 'avatar_url');
      await goDeliverState.saveProfileToPrefs(avatarBase64: base64Encode(await pickedFile.readAsBytes()));
      if (mounted) {
        setState(() {
          _profileData ??= {};
          _profileData!['avatar_url'] = url;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('✓ Photo de profil mise à jour !'), backgroundColor: Color(0xFF00BFA5)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${T.error}: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isUploadingAvatar = false);
    }
  }

  // ── TextField ─────────────────────────────────────────────
  Widget _buildTextField({required String label, required TextEditingController controller,
      required IconData icon, required String hint, TextInputType keyboardType = TextInputType.text}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _textP)),
      const SizedBox(height: 8),
      TextField(
        controller: controller, keyboardType: keyboardType,
        style: TextStyle(color: _textP),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: const Color(0xFF2979FF), size: 20),
          hintText: hint, hintStyle: TextStyle(color: _textS),
          filled: true, fillColor: AppTheme.inputFill(_isDark),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: _border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: _border)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12))),
    ]);
  }

  // ── Modifier profil ───────────────────────────────────────
  void _ouvrirModifierProfil() {
    String sheetMethode = _methodePaiement;
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: _card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => DraggableScrollableSheet(
          expand: false, initialChildSize: 0.75, maxChildSize: 0.95, minChildSize: 0.6,
          builder: (_, sc) => Container(
            color: _card,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ListView(controller: sc, children: [
              Center(child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: _textS.withOpacity(0.3), borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              Text(T.editInfo, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _textP)),
              const SizedBox(height: 24),
              _buildTextField(label: T.fullName, controller: _nomController, icon: Icons.person_outline, hint: T.fullName),
              const SizedBox(height: 16),
              _buildTextField(label: T.phone, controller: _telephoneController, icon: Icons.phone_outlined, hint: '+226 67 56 71 84', keyboardType: TextInputType.phone),
              const SizedBox(height: 16),
              _buildTextField(label: T.email, controller: _emailController, icon: Icons.email_outlined, hint: 'chekete10@gmail.com', keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 16),
              _buildTextField(label: T.address, controller: _adresseController, icon: Icons.location_on_outlined, hint: T.city),
              const SizedBox(height: 16),
              Text(T.paymentMethods, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _textP)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(border: Border.all(color: _border), borderRadius: BorderRadius.circular(10), color: AppTheme.inputFill(_isDark)),
                child: DropdownButton<String>(
                  value: sheetMethode, isExpanded: true, underline: const SizedBox(),
                  dropdownColor: _card, style: TextStyle(color: _textP, fontSize: 14),
                  items: ['Orange Money', 'Moov Money', 'Carte bancaire', 'Compte bancaire']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e, style: TextStyle(color: _textP)))).toList(),
                  onChanged: (val) { if (val != null) setSheetState(() => sheetMethode = val); })),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(child: OutlinedButton(
                  onPressed: () => Navigator.pop(sheetCtx),
                  style: OutlinedButton.styleFrom(side: BorderSide(color: _textS),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12)),
                  child: Text(T.cancel, style: TextStyle(color: _textS)))),
                const SizedBox(width: 12),
                Expanded(child: ElevatedButton(
                  onPressed: () async {
                    final parts = _nomController.text.trim().split(' ');
                    final d = {'first_name': parts.first, 'last_name': parts.skip(1).join(' '),
                      'phone': _telephoneController.text, 'city': _adresseController.text, 'payment_method': sheetMethode};
                    setState(() { _profileData = {...?_profileData, ...d}; _methodePaiement = sheetMethode; });
                    Navigator.pop(sheetCtx);
                    await SupabaseService.updateProfile(d);
                    if (mounted) _loadProfile();
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2979FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12)),
                  child: Text(T.save, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
              ]),
              const SizedBox(height: 20),
            ]),
          ),
        ),
      ),
    );
  }

  // ── Changer compte ────────────────────────────────────────
  void _ouvrirChangerCompte() {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: _card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Container(
            color: _card,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: _textS.withOpacity(0.3), borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              Row(children: [
                Container(padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF2979FF), Color(0xFF00BFA5)]),
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.swap_horiz_rounded, color: Colors.white, size: 18)),
                const SizedBox(width: 10),
                Text(T.myAccounts, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textP)),
              ]),
              const SizedBox(height: 6),
              Text('${_activeRoles.length} ${T.multiAccountsActive}', style: TextStyle(fontSize: 13, color: _textS)),
              const SizedBox(height: 20),
              if (_activeRoles.contains('acheteur'))
                _ligneCompte(icone: Icons.shopping_bag_outlined, label: T.buyer, description: T.browseProducts, actif: false,
                    onTap: () { Navigator.pop(sheetCtx); Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeAcheteurScreen())); }),
              if (_activeRoles.contains('livreur'))
                Padding(padding: const EdgeInsets.only(top: 10),
                  child: _ligneCompte(icone: Icons.delivery_dining, label: T.driver, description: T.deliveries, actif: true,
                      onTap: () => Navigator.pop(sheetCtx))),
              if (_activeRoles.contains('vendeur'))
                Padding(padding: const EdgeInsets.only(top: 10),
                  child: _ligneCompte(icone: Icons.store_outlined, label: T.seller, description: T.manageShop, actif: false,
                      onTap: () { Navigator.pop(sheetCtx); Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeVendeurScreen())); })),
              const SizedBox(height: 8),
              Container(padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFF2979FF).withOpacity(0.06), borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFF2979FF)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(T.activateMoreAccounts,
                      style: TextStyle(fontSize: 11.5, color: const Color(0xFF2979FF).withOpacity(0.9)))),
                ])),
              const SizedBox(height: 12),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _ligneCompte({required IconData icone, required String label, required String description,
      required bool actif, required VoidCallback onTap}) {
    const blue = Color(0xFF2979FF);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: actif ? blue.withOpacity(0.08) : _secBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: actif ? blue : _border, width: actif ? 1.5 : 1)),
        child: Row(children: [
          Container(width: 42, height: 42,
            decoration: BoxDecoration(color: actif ? blue.withOpacity(0.15) : _border.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icone, color: actif ? blue : _textS, size: 22)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: actif ? blue : _textP)),
            Text(description, style: TextStyle(fontSize: 12, color: _textS)),
          ])),
          if (actif)
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: blue, borderRadius: BorderRadius.circular(10)),
                child: Text(T.active, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)))
          else
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _textS),
        ]),
      ),
    );
  }

  Widget _buildSection({required String title, required List<Widget> items}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(color: _secBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: _border)),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _textP)),
          const SizedBox(height: 12),
          ...items,
        ])));
  }

  Widget _buildMenuItem({required IconData icon, required String label, Widget? trailing, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          Icon(icon, size: 20, color: _textS),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(fontSize: 14, color: _textP))),
          trailing ?? Icon(Icons.chevron_right, color: _textS, size: 20),
        ])));
  }

  @override
  Widget build(BuildContext context) {
    final badge = _badgeNiveau;
    final avatarUrl = _profileData?['avatar_url']?.toString();
    final avatarBase64 = goDeliverState.currentUserAvatarBase64;
    final name = _isLoadingProfile ? ''
        : '${_profileData?['first_name'] ?? ''} ${_profileData?['last_name'] ?? ''}'.trim();

    return Scaffold(
      backgroundColor: _bg,
      body: SingleChildScrollView(
        child: Column(children: [
          // ── Header ──
          Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
            ClipPath(
              clipper: _HeaderCurveClipper(),
              child: Container(
                height: R.imgH(context, 0.29, min: 180, max: 300), width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFF42A5F5), Color(0xFF2979FF), Color(0xFF1565C0)],
                    stops: [0.0, 0.5, 1.0])),
                child: Stack(children: [
                  Positioned(top: -30, right: -30,
                    child: Container(width: 160, height: 160,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.1)))),
                  Positioned(top: 50, left: 16,
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(width: 40, height: 40,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.15)),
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
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white.withOpacity(0.35))),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.workspaces_outline, color: Colors.white, size: 16),
                            const SizedBox(width: 6),
                            Text('${_activeRoles.length} ${T.change}',
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                          ])))),
                ])),
            ),
            Positioned(bottom: -55,
              child: GestureDetector(
                onTap: _pickAndUploadAvatar,
                child: Stack(children: [
                  Container(width: R.avatarR(context, 60) * 2, height: R.avatarR(context, 60) * 2,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        border: Border.all(color: _card, width: 4),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, 4))]),
                    child: CircleAvatar(
                      radius: 56, backgroundColor: const Color(0xFFD6ECFF),
                      backgroundImage: SupabaseService.safeImageProvider(avatarUrl ?? avatarBase64),
                      child: SupabaseService.safeImageProvider(avatarUrl ?? avatarBase64) == null
                          ? const Icon(Icons.person, size: 60, color: Color(0xFF90CAF9)) : null)),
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
            Text(name.isEmpty ? (appSettings.isFrench ? 'Livreur' : 'Driver') : name,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _textP)),
            const SizedBox(height: 4),
            Text(SupabaseService.client.auth.currentUser?.email ?? '',
                style: TextStyle(fontSize: 13, color: _textS)),
          ],

          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _ouvrirModifierProfil,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF2979FF)),
              foregroundColor: const Color(0xFF2979FF),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8)),
            child: Text(T.editProfile, style: const TextStyle(fontWeight: FontWeight.w600))),

          const SizedBox(height: 20),

          // ── Badge niveau ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  (badge['couleur'] as Color).withOpacity(0.15),
                  (badge['couleur'] as Color).withOpacity(0.05)]),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: (badge['couleur'] as Color).withOpacity(0.3))),
              child: Column(children: [
                Row(children: [
                  Container(width: 50, height: 50,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: badge['couleur'] as Color),
                    child: Icon(badge['icon'] as IconData, color: Colors.white, size: 26)),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${T.level} : ${badge['label']}',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: badge['couleur'] as Color)),
                    Text(badge['description'] as String, style: TextStyle(fontSize: 12, color: _textS)),
                    if (badge['prochainNiveau'] != null)
                      Text(
                        appSettings.isFrench
                            ? 'Encore ${badge['restant']} livraisons pour ${badge['prochainNiveau']}'
                            : 'Still ${badge['restant']} deliveries to ${badge['prochainNiveau']}',
                        style: TextStyle(fontSize: 11, color: badge['couleur'] as Color, fontWeight: FontWeight.w500)),
                  ])),
                ]),
                const SizedBox(height: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(T.beginner, style: TextStyle(fontSize: 10, color: _textS)),
                    if (badge['prochainNiveau'] != null)
                      Text(badge['prochainNiveau'] as String, style: TextStyle(fontSize: 10, color: _textS)),
                  ]),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: badge['progression'] as double,
                      backgroundColor: _border,
                      color: badge['couleur'] as Color,
                      minHeight: 8)),
                ]),
              ]))),

          const SizedBox(height: 16),

          // ── Disponibilité ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(color: _secBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: _border)),
              child: Row(children: [
                Container(width: 10, height: 10,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                      color: _isAvailable ? const Color(0xFF43A047) : Colors.red)),
                const SizedBox(width: 10),
                Expanded(child: Text(_isAvailable ? T.available : T.busy,
                    style: TextStyle(fontWeight: FontWeight.w600,
                        color: _isAvailable ? const Color(0xFF43A047) : Colors.red))),
                Switch(value: _isAvailable, onChanged: (val) => goDeliverState.setAvailable(val),
                    activeColor: const Color(0xFF43A047)),
              ]))),

          const SizedBox(height: 16),

          _buildSection(title: T.payments, items: [
            _buildMenuItem(icon: Icons.account_balance_wallet_outlined, label: T.balance,
              trailing: Text('${_solde.toStringAsFixed(0)} FCFA',
                  style: const TextStyle(color: Color(0xFF2979FF), fontWeight: FontWeight.bold)),
              onTap: () {}),
            _buildMenuItem(icon: Icons.history, label: T.paymentHistory,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HistoriquePaiementsScreen()))),
            _buildMenuItem(icon: Icons.credit_card, label: T.paymentMethods,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransfertArgentScreen()))),
          ]),

          const SizedBox(height: 12),

          _buildSection(title: T.driverManagement, items: [
            _buildMenuItem(icon: Icons.map_outlined, label: T.deliveryZone,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ZoneLivraisonScreen()))),
            _buildMenuItem(icon: Icons.badge_outlined, label: T.myDocuments,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KycVerificationScreen()))),
            _buildMenuItem(icon: Icons.query_stats_rounded, label: T.myStats,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatsLivreurScreen()))),
          ]),

          const SizedBox(height: 12),

          _buildSection(title: T.settings, items: [
            _buildMenuItem(icon: Icons.headset_mic_outlined, label: T.contactSupport,
              onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => const ChatScreen(nomInterlocuteur: 'Support GoDeliver',
                      interlocuteurDisponible: true, isSupportChat: true)))),
            _buildMenuItem(icon: Icons.notifications_outlined, label: T.notifications,
              trailing: Switch(value: _notificationsEnabled,
                  onChanged: (val) => setState(() => _notificationsEnabled = val),
                  activeColor: const Color(0xFF2979FF))),
          ]),

          const SizedBox(height: 12),

          const LanguageThemeSettingsWidget(),

          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false),
                icon: const Icon(Icons.logout, color: Colors.red),
                label: Text(T.logout, style: const TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14))))),

          const SizedBox(height: 30),
        ]),
      ),
    );
  }
}

class _HeaderCurveClipper extends CustomClipper<Path> {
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
