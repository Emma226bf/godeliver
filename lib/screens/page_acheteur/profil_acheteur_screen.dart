import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/supabase_service.dart';
import '../page_connexion/login_screen.dart';
import '../page_connexion/register_screen.dart';
import 'home_acheteur_screen.dart';
import '../page_livreur/home_livreur_screen.dart';
import '../page_vendeur/home_vendeur_screen.dart';
import '../page_connexion/inscription_livreur_screen.dart';
import '../page_connexion/inscription_vendeur_screen.dart';
import 'historique_achats_screen.dart';
import 'abonnements_acheteur_screen.dart';
import 'abonnement_invite_screen.dart';
import '../historique_paiements_screen.dart';

import '../../services/godeliver_state.dart';
import 'dart:convert';
import 'messagerie_acheteur_screen.dart';
import '../chat_screen.dart';

class ProfilAcheteurScreen extends StatefulWidget {
  const ProfilAcheteurScreen({super.key});

  @override
  State<ProfilAcheteurScreen> createState() => _ProfilAcheteurScreenState();
}

class _ProfilAcheteurScreenState extends State<ProfilAcheteurScreen> {
  bool _notificationsEnabled = true;
  bool _isUploadingAvatar = false;

  static const Color _primaryColor = Color(0xFF2196F3);
  static const Color _accentColor = Color(0xFF00BFA5);
  static const Color _backgroundColor = Color(0xFFF4F7FB);
  static const Color _cardColor = Colors.white;
  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textGrey = Color(0xFF6B7280);

  // ── Gestion du profil ──
  Map<String, dynamic>? _profileData;
  String? _email;
  bool _isLoadingProfile = true;

  // ── Multi-comptes (acheteur / vendeur / livreur) ──
  // Le sélecteur "Changer" dans l'AppBar et le menu de changement de
  // compte ne s'affichent que si l'utilisateur a effectivement plus
  // d'un rôle actif (ex: acheteur + vendeur). Avec un seul rôle, ces
  // éléments d'interface seraient trompeurs (donnent l'impression
  // qu'on peut changer de compte alors qu'il n'y en a qu'un).
  List<String> _activeRoles = ['acheteur'];
  bool get _hasMultipleAccounts => _activeRoles.length > 1;

  // ── Realtime subscription ──
  RealtimeChannel? _profileChannel;

  // ── Contrôleurs pour la modification ──
  late TextEditingController _nomController;
  late TextEditingController _telephoneController;
  late TextEditingController _emailController;
  late TextEditingController _adresseController;

  // ── Auto-sauvegarde avec debounce ──
  Timer? _autoSaveDebounce;
  static const Duration _autoSaveDuration = Duration(seconds: 2);
  bool _isSaving = false;
  Map<String, dynamic> _lastSavedData = {};

  @override
  void initState() {
    super.initState();
    _loadProfile();

    // Initialiser les contrôleurs
    _nomController = TextEditingController(text: '');
    _telephoneController = TextEditingController(text: '');
    _emailController = TextEditingController(text: '');
    _adresseController = TextEditingController(text: '');

    // ── Ajouter les listeners pour l'auto-sauvegarde ──
    _nomController.addListener(_scheduleAutoSave);
    _telephoneController.addListener(_scheduleAutoSave);
    _adresseController.addListener(_scheduleAutoSave);

    // ── Supabase Realtime : écoute les modifications du profil ──
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId != null) {
      _profileChannel = SupabaseService.client
          .channel('profile_changes_$userId')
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
              // Mise à jour automatique dès qu'une modification est détectée
              if (mounted) {
                setState(() {
                  _profileData = payload.newRecord;
                  final data = payload.newRecord;
                  _nomController.text =
                      '${data['first_name'] ?? ''} ${data['last_name'] ?? ''}'
                          .trim();
                  _telephoneController.text = data['phone'] ?? '';
                  _adresseController.text = data['city'] ?? '';
                });
              }
            },
          )
          .subscribe();
    }
  }

  @override
  void dispose() {
    _autoSaveDebounce?.cancel();
    _profileChannel?.unsubscribe();
    _nomController.dispose();
    _telephoneController.dispose();
    _emailController.dispose();
    _adresseController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await SupabaseService.getProfile();
      final user = SupabaseService.client.auth.currentUser;
      // Chargement des rôles actifs (acheteur/vendeur/livreur) en
      // parallèle pour décider si le sélecteur multi-comptes doit
      // s'afficher dans l'AppBar.
      final activeRoles = await SupabaseService.getActiveRoles();
      if (mounted) {
        setState(() {
          _profileData = profile;
          _email = user?.email;
          _isLoadingProfile = false;
          _activeRoles = activeRoles;

          // Initialiser les contrôleurs avec les données
          _nomController.text =
              '${profile?['first_name'] ?? ''} ${profile?['last_name'] ?? ''}'
                  .trim();
          _telephoneController.text = profile?['phone'] ?? '';
          _emailController.text = _email ?? '';
          _adresseController.text = profile?['city'] ?? '';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  // ── Auto-sauvegarde avec debounce ──
  void _scheduleAutoSave() {
    // Annuler le debounce précédent
    _autoSaveDebounce?.cancel();

    // Planifier une nouvelle sauvegarde
    _autoSaveDebounce = Timer(_autoSaveDuration, _autoSaveProfile);
  }

  Future<void> _autoSaveProfile() async {
    if (_isSaving) return; // Éviter les sauvegardes en parallèle

    try {
      final parts = _nomController.text.trim().split(' ');
      final firstName = parts.isNotEmpty ? parts.first : '';
      final lastName = parts.length > 1 ? parts.skip(1).join(' ') : '';

      final newData = {
        'first_name': firstName,
        'last_name': lastName,
        'phone': _telephoneController.text,
        'city': _adresseController.text,
      };

      // Vérifier si les données ont vraiment changé
      if (newData == _lastSavedData) {
        return; // Pas de modification, pas besoin de sauvegarder
      }

      setState(() => _isSaving = true);

      // Sauvegarder sur Supabase
      await SupabaseService.updateProfile(newData);

      // Mettre à jour les dernières données sauvegardées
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
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() => _isUploadingAvatar = true);
      try {
        final url = await SupabaseService.uploadImage(
          pickedFile,
          'avatars',
          'profile_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        await SupabaseService.updateProfile({'avatar_url': url});

        setState(() {
          if (_profileData != null) {
            _profileData!['avatar_url'] = url;
          }
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Erreur: $e')));
        }
      } finally {
        if (mounted) {
          setState(() => _isUploadingAvatar = false);
        }
      }
    }
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _isUploadingAvatar = true);
      try {
        final bytes = await pickedFile.readAsBytes();
        await goDeliverState.saveProfileToPrefs(
          avatarBase64: base64Encode(bytes),
        );
        setState(() {});
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo de profil mise à jour !')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Erreur: $e')));
        }
      } finally {
        if (mounted) setState(() => _isUploadingAvatar = false);
      }
    }
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: _textDark,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: _primaryColor, size: 20),
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.grey),
            filled: true,
            fillColor: const Color(0xFFF5F7FA),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  void _ouvrirModifierProfil() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.6,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ListView(
            controller: scrollController,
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
              const Text(
                'Modifier vos informations',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Mettez à jour vos données personnelles',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                label: 'Nom complet',
                controller: _nomController,
                icon: Icons.person_outline,
                hint: 'Votre nom complet',
              ),
              const SizedBox(height: 16),
              _buildTextField(
                label: 'Téléphone',
                controller: _telephoneController,
                icon: Icons.phone_outlined,
                hint: '+226 XX XX XX XX',
              ),
              const SizedBox(height: 16),
              _buildTextField(
                label: 'Email',
                controller: _emailController,
                icon: Icons.email_outlined,
                hint: 'votre@email.com',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                label: 'Adresse',
                controller: _adresseController,
                icon: Icons.location_on_outlined,
                hint: 'Votre adresse',
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.grey),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Annuler',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        // Auto-save sera déclenché par les listeners
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Enregistrer',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _ouvrirSupport() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        height: MediaQuery.of(context).size.height * 0.6,
        child: ListView(
          shrinkWrap: true,
          children: [
            const SizedBox(height: 30),
            const Text(
              'Support Assistance',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Comment pouvons-nous vous aider aujourd\'hui ?',
              style: TextStyle(fontSize: 14, color: _textGrey),
            ),
            const SizedBox(height: 24),
            _buildSupportOption(
              icon: Icons.chat_rounded,
              color: const Color(0xFF25D366),
              title: 'WhatsApp Support',
              subtitle: 'Discutez avec nous en direct',
              onTap: () => _launchURL('https://wa.me/22600000000'),
            ),
            const SizedBox(height: 12),
            _buildSupportOption(
              icon: Icons.phone_in_talk_rounded,
              color: _primaryColor,
              title: 'Appeler le Support',
              subtitle: 'Disponible 24h/24 et 7j/7',
              onTap: () => _launchURL('tel:+22600000000'),
            ),
            const SizedBox(height: 12),
            _buildSupportOption(
              icon: Icons.mail_outline_rounded,
              color: Colors.orange,
              title: 'Envoyer un Email',
              subtitle: 'Réponse sous 24h',
              onTap: () => _launchURL('mailto:support@godeliver.com'),
            ),
            const SizedBox(height: 12),
            _buildSupportOption(
              icon: Icons.forum_rounded,
              color: const Color(0xFF2979FF),
              title: 'Chat en direct',
              subtitle: 'Discutez avec notre équipe dans l\'application',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ChatScreen(
                      nomInterlocuteur: 'Support GoDeliver',
                      interlocuteurDisponible: true,
                      isSupportChat: true,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportOption({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _textDark,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: _textGrey),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: color.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Impossible d\'ouvrir $urlString')),
          );
        }
      }
    } catch (e) {
      debugPrint('Error launching URL: $e');
    }
  }

  // ── Sélecteur de comptes (multi-rôles) ──────────────────────────────
  // N'affiche QUE les rôles réellement actifs pour cet utilisateur
  // (acheteur est toujours présent ; vendeur/livreur seulement si une
  // boutique ou un véhicule existe en base). Si un seul rôle est actif,
  // cette feuille ne doit jamais être ouverte (voir _hasMultipleAccounts
  // côté appelant).
  void _ouvrirChangerCompte() {
    final infosParRole = <String, Map<String, dynamic>>{
      'acheteur': {
        'icone': Icons.shopping_bag_outlined,
        'label': 'Acheteur',
        'description': 'Parcourir et acheter des produits',
        'onTap': (BuildContext ctx) => Navigator.pop(ctx),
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
        'onTap': (BuildContext ctx) {
          Navigator.pop(ctx);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeVendeurScreen()),
          );
        },
      },
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
        ),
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
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2979FF), Color(0xFF00BFA5)],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.swap_horiz_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Mes comptes GoDeliver',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _textDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${_activeRoles.length} comptes actifs sur cet appareil',
                  style: const TextStyle(fontSize: 13, color: _textGrey),
                ),
                const SizedBox(height: 20),
                // Génère une ligne uniquement pour les rôles réellement
                // actifs, dans un ordre stable (acheteur, livreur, vendeur).
                for (final role in ['acheteur', 'livreur', 'vendeur'])
                  if (_activeRoles.contains(role))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ligneCompte(
                        icone: infosParRole[role]!['icone'] as IconData,
                        label: infosParRole[role]!['label'] as String,
                        description:
                            infosParRole[role]!['description'] as String,
                        actif: role == 'acheteur',
                        onTap: () => (infosParRole[role]!['onTap']
                            as void Function(BuildContext))(sheetCtx),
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
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: _primaryColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Activez plus de comptes via "Évoluer sur GoDeliver".',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: _primaryColor.withValues(alpha: 0.9),
                          ),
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
              child: Icon(
                icone,
                color: actif ? _primaryColor : Colors.grey,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: actif ? _primaryColor : _textDark,
                    ),
                  ),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 12, color: _textGrey),
                  ),
                ],
              ),
            ),
            if (actif)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _primaryColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Actif',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: _textGrey,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    final name =
        '${_profileData?['first_name'] ?? ''} ${_profileData?['last_name'] ?? ''}'
            .trim();

    return Column(
      children: [
        // ── Zone gradient + vague ──
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // Fond dégradé avec vague en bas
            ClipPath(
              clipper: _ProfileWaveClipper(),
              child: Container(
                height: 220,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF2196F3),
                      Color(0xFF1565C0),
                      Color(0xFF0D47A1),
                    ],
                    stops: [0.0, 0.55, 1.0],
                  ),
                ),
                child: Stack(
                  children: [
                    // Cercles décoratifs subtils
                    Positioned(
                      top: -30,
                      right: -30,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.07),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 30,
                      left: -20,
                      child: Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.05),
                        ),
                      ),
                    ),
                    // Titre centré
                    Positioned(
                      top: 52,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Text(
                          'Mon Profil',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    // Bouton retour
                    Positioned(
                      top: 44,
                      left: 4,
                      child: IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        onPressed: () => Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HomeAcheteurScreen(),
                          ),
                        ),
                      ),
                    ),
                    // Badge "Multi-comptes" — visible uniquement si
                    // l'utilisateur a réellement plus d'un rôle actif.
                    if (_hasMultipleAccounts)
                      Positioned(
                        top: 54,
                        right: 16,
                        child: GestureDetector(
                          onTap: _ouvrirChangerCompte,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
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
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${_activeRoles.length} comptes',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Avatar centré sur la vague
            Positioned(
              bottom: -55,
              child: GestureDetector(
                onTap: _pickAndUploadAvatar,
                child: Stack(
                  children: [
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2196F3), Color(0xFF0D47A1)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1565C0).withValues(alpha: 0.3),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        backgroundColor: const Color(0xFFBBDEFB),
                        backgroundImage: _profileData?['avatar_url'] != null
                            ? NetworkImage(_profileData!['avatar_url'])
                            : null,
                        child: _profileData?['avatar_url'] == null
                            ? const Icon(
                                Icons.person_rounded,
                                size: 55,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                    // Icône caméra
                    Positioned(
                      bottom: 2,
                      right: 2,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF2196F3),
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: _isUploadingAvatar
                            ? const Padding(
                                padding: EdgeInsets.all(6.0),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 68),

        // Nom
        Text(
          name.isEmpty ? 'Invité' : name,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: _textDark,
          ),
        ),
        const SizedBox(height: 6),
        // Email ou bouton S'inscrire
        _email != null
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF00BFA5),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _email!,
                    style: const TextStyle(fontSize: 14, color: _textGrey),
                  ),
                ],
              )
            : GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RegisterScreen()),
                ),
                child: Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2979FF), Color(0xFF00BFA5)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2979FF).withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.person_add_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'S\'inscrire',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildDashedDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        children: List.generate(
          30,
          (index) => Expanded(
            child: Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              color: Colors.grey.withValues(alpha: 0.3),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: _ouvrirModifierProfil,
          child: _buildCircularButton(Icons.edit_rounded),
        ),
        const SizedBox(width: 20),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MessagerieAcheteurScreen()),
          ),
          child: _buildCircularButton(Icons.chat_bubble_rounded),
        ),
        const SizedBox(width: 20),
        _buildCircularButton(Icons.more_horiz_rounded),
      ],
    );
  }

  Widget _buildCircularButton(IconData icon) {
    return Container(
      width: 55,
      height: 55,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: _textGrey, size: 24),
    );
  }

  Widget _buildMenuSection(List<Widget> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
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
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    Color? labelColor,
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
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: labelColor ?? _textDark,
        ),
      ),
      trailing:
          trailing ??
          const Icon(
            Icons.arrow_forward_ios_rounded,
            size: 14,
            color: _textGrey,
          ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }

  Widget _buildEvoluerSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1565C0), Color(0xFF00BFA5)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.rocket_launch_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Évoluer sur GoDeliver',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Gagnez de l\'argent en rejoignant notre réseau',
            style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const InscriptionLivreurScreen(
                        email: '',
                        password: '',
                        phone: '',
                        role: 'livreur',
                        firstName: '',
                        lastName: '',
                      ),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1565C0), Color(0xFF1976D2)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1565C0).withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.delivery_dining_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Devenir\nLivreur',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Livrez et gagnez',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'S\'inscrire',
                            style: TextStyle(
                              color: Color(0xFF1565C0),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const InscriptionVendeurScreen(
                        email: '',
                        password: '',
                        phone: '',
                        role: 'client_vendeur',
                        firstName: '',
                        lastName: '',
                      ),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF00897B), Color(0xFF00BFA5)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF00BFA5).withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.storefront_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Devenir\nVendeur',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Ouvrez votre boutique',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'S\'inscrire',
                            style: TextStyle(
                              color: Color(0xFF00897B),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 25),
            _buildDashedDivider(),
            const SizedBox(height: 25),
            _buildQuickActions(),
            const SizedBox(height: 30),
            _buildMenuSection([
              _buildMenuItem(
                icon: Icons.storefront_outlined,
                label: 'Abonnement',
                onTap: () {
                  final isGuest = SupabaseService.client.auth.currentUser == null;
                  if (isGuest) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AbonnementInviteScreen(),
                      ),
                    );
                    return;
                  }

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AbonnementsAcheteurScreen(),
                    ),
                  );
                },
              ),
              _buildMenuItem(
                icon: Icons.credit_card_rounded,
                label: 'Paiements',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const HistoriquePaiementsScreen(),
                  ),
                ),
              ),
              _buildMenuItem(
                icon: Icons.history_rounded,
                label: 'Historique de mes commandes',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const HistoriqueAchatsScreen(),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            _buildEvoluerSection(),
            const SizedBox(height: 20),
            _buildMenuSection([
              _buildMenuItem(
                icon: Icons.help_outline_rounded,
                label: 'Support Assistance',
                onTap: _ouvrirSupport,
              ),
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
                icon: Icons.logout_rounded,
                label: 'Se déconnecter',
                labelColor: Colors.redAccent,
                onTap: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                ),
              ),
            ]),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

/// Clipper qui crée une vague convexe (dôme vers le bas) en bas du header profil
class _ProfileWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 55);
    path.quadraticBezierTo(
      size.width / 2,
      size.height + 25,
      size.width,
      size.height - 55,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
