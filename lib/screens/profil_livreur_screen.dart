import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_screen.dart';
import 'home_acheteur_screen.dart';
import 'home_vendeur_screen.dart';
import 'chekete/stats_livreur_screen.dart';
import 'historique_paiements_screen.dart';
import 'transfert_argent_screen.dart';
import 'kyc_verification_screen.dart';
import 'chat_screen.dart';
import 'zone_livraison_screen.dart';



import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '../services/supabase_service.dart';
import '../services/godeliver_state.dart';
class ProfilLivreurScreen extends StatefulWidget {
  const ProfilLivreurScreen({super.key});

  @override
  State<ProfilLivreurScreen> createState() => _ProfilLivreurScreenState();
}

class _ProfilLivreurScreenState extends State<ProfilLivreurScreen> {
  bool _notificationsEnabled = true;
  String _selectedLanguage = 'Français';
  String _selectedTheme = 'Clair';
  bool get _isAvailable => goDeliverState.isAvailable;

  String _periodeGains = 'Semaine';
  String _periodeStats = 'Semaine';

  final List<String> _mois = [
    'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
    'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'
  ];

  final List<int> _tauxLivraisonParMois = [
    92, 90, 95, 93, 94, 91, 89, 90, 92, 94, 93, 92
  ];

  final List<int> _distanceParMois = [
    480, 520, 610, 560, 570, 540, 500, 530, 590, 620, 600, 630
  ];

  final Map<String, dynamic> _donneesStats = {
    'Jour': {'taux': 96, 'distance': 72, 'label': 'Aujourd\'hui'},
    'Semaine': {'taux': 92, 'distance': 320, 'label': 'Cette semaine'},
    'Mois': {'taux': 94, 'distance': 1280, 'label': 'Ce mois'},
    'Année': {
      'taux': 93,
      'distance': 6720,
      'label': 'Année en cours',
    },
  };

  static const Color _blue = Color(0xFF2979FF);

  final Map<String, List<Map<String, dynamic>>> _donneesGains = {
    'Semaine': [
      {'label': 'Lun', 'valeur': 2500},
      {'label': 'Mar', 'valeur': 4000},
      {'label': 'Mer', 'valeur': 1500},
      {'label': 'Jeu', 'valeur': 5000},
      {'label': 'Ven', 'valeur': 3500},
      {'label': 'Sam', 'valeur': 6000},
      {'label': 'Dim', 'valeur': 2000},
    ],
    'Mois': [
      {'label': 'Jan', 'valeur': 55000},
      {'label': 'Fév', 'valeur': 48000},
      {'label': 'Mar', 'valeur': 72000},
      {'label': 'Avr', 'valeur': 63000},
      {'label': 'Mai', 'valeur': 85000},
      {'label': 'Jun', 'valeur': 70000},
      {'label': 'Jul', 'valeur': 78000},
      {'label': 'Aoû', 'valeur': 65000},
      {'label': 'Sep', 'valeur': 82000},
      {'label': 'Oct', 'valeur': 90000},
      {'label': 'Nov', 'valeur': 75000},
      {'label': 'Déc', 'valeur': 88000},
    ],
    'Année': [
      {'label': 'Jan 26', 'valeur': 55000},
      {'label': 'Fév 26', 'valeur': 48000},
      {'label': 'Mar 26', 'valeur': 72000},
      {'label': 'Avr 26', 'valeur': 63000},
      {'label': 'Mai 26', 'valeur': 85000},
      {'label': 'Jun 26', 'valeur': 70000},
      {'label': 'Jul 26', 'valeur': 78000},
      {'label': 'Aoû 26', 'valeur': 65000},
      {'label': 'Sep 26', 'valeur': 82000},
      {'label': 'Oct 26', 'valeur': 90000},
      {'label': 'Nov 26', 'valeur': 75000},
      {'label': 'Déc 26', 'valeur': 88000},
    ],
  };

  Map<String, dynamic> get _badgeNiveau {
    const int livraisons = 47;
    if (livraisons >= 100) {
      return {
        'label': 'Expert',
        'icon': Icons.military_tech,
        'couleur': const Color(0xFFFFD700),
        'description': '100+ livraisons',
        'progression': 1.0,
        'prochainNiveau': null,
        'restant': 0,
      };
    } else if (livraisons >= 50) {
      return {
        'label': 'Confirmé',
        'icon': Icons.verified,
        'couleur': const Color(0xFF2979FF),
        'description': '50+ livraisons',
        'progression': livraisons / 100.0,
        'prochainNiveau': 'Expert',
        'restant': 100 - livraisons,
      };
    } else {
      return {
        'label': 'Débutant',
        'icon': Icons.star_outline,
        'couleur': const Color(0xFF43A047),
        'description': 'Moins de 50 livraisons',
        'progression': livraisons / 50.0,
        'prochainNiveau': 'Confirmé',
        'restant': 50 - livraisons,
      };
    }
  }

  Map<String, dynamic>? _profileData;
  String? _email;
  bool _isLoadingProfile = true;
  bool _isUploadingAvatar = false;

  // ── Supabase Realtime ──
  RealtimeChannel? _profileChannel;

  // ── Contrôleurs pour la modification ──
  late TextEditingController _nomController;
  late TextEditingController _telephoneController;
  late TextEditingController _emailController;
  late TextEditingController _adresseController;
  String _methodePaiement = 'Orange Money';
  String _typeVehicule = 'Moto';

  // ── Auto-sauvegarde avec debounce ──
  Timer? _autoSaveDebounce;
  static const Duration _autoSaveDuration = Duration(seconds: 2);
  bool _isSaving = false;
  Map<String, dynamic> _lastSavedData = {};

  @override
  void initState() {
    super.initState();
    _loadProfile();
    goDeliverState.addListener(_refresh);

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
                  _adresseController.text = data['address'] ?? '';
                  _methodePaiement =
                      data['payment_method'] ?? 'Orange Money';
                  _typeVehicule =
                      data['vehicle_type'] ?? 'Moto';
                });
              }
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
    _autoSaveDebounce?.cancel(); // Annuler le debounce en attente
    _profileChannel?.unsubscribe();
    goDeliverState.removeListener(_refresh);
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
      if (mounted) {
        setState(() {
          _profileData = profile;
          _email = user?.email;
          _isLoadingProfile = false;
          
          // Initialiser les contrôleurs avec les données
          _nomController.text = '${profile?['first_name'] ?? ''} ${profile?['last_name'] ?? ''}'.trim();
          _telephoneController.text = profile?['phone'] ?? '';
          _emailController.text = _email ?? '';
          _adresseController.text = profile?['address'] ?? '';
          _methodePaiement = profile?['payment_method'] ?? 'Orange Money';
          _typeVehicule = profile?['vehicle_type'] ?? 'Moto';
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
      final firstName = parts.first;
      final lastName = parts.skip(1).join(' ');

      final newData = {
        'first_name': firstName,
        'last_name': lastName,
        'phone': _telephoneController.text,
        'address': _adresseController.text,
        'payment_method': _methodePaiement,
        'vehicle_type': _typeVehicule,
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
            backgroundColor: Color(0xFF43A047),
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
        final bytes = await pickedFile.readAsBytes();
        final base64String = base64Encode(bytes);
        
        await goDeliverState.saveProfileToPrefs(avatarBase64: base64String);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo de profil mise à jour localement !')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur lors de la sauvegarde: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isUploadingAvatar = false);
      }
    }
  }

  // ─── Bottom sheet : modifier le profil ─────────────────────────
  void _ouvrirModifierProfil() {
    // Copie locale pour l'état interne du bottom sheet
    String sheetMethodePaiement = _methodePaiement;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => DraggableScrollableSheet(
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
                // ── Handle ──
                Center(
                  child: Container(
                    width: 40, height: 4,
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
                    fontSize: 18, fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Mettez à jour vos données personnelles',
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 24),

                // ── Champ Nom ──
                _buildTextField(
                  label: 'Nom complet',
                  controller: _nomController,
                  icon: Icons.person_outline,
                  hint: 'Votre nom complet',
                ),
                const SizedBox(height: 16),

                // ── Champ Téléphone ──
                _buildTextField(
                  label: 'Téléphone',
                  controller: _telephoneController,
                  icon: Icons.phone_outlined,
                  hint: '+226 XX XX XX XX',
                ),
                const SizedBox(height: 16),

                // ── Champ Email (lecture seule) ──
                _buildTextField(
                  label: 'Email',
                  controller: _emailController,
                  icon: Icons.email_outlined,
                  hint: 'votre@email.com',
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),

                // ── Champ Adresse ──
                _buildTextField(
                  label: 'Adresse',
                  controller: _adresseController,
                  icon: Icons.location_on_outlined,
                  hint: 'Votre adresse',
                ),
                const SizedBox(height: 16),

                // ── Méthode de paiement ──
                const Text(
                  'Méthode de paiement',
                  style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  // StatefulBuilder gère l'état local du dropdown
                  child: DropdownButton<String>(
                    value: sheetMethodePaiement,
                    isExpanded: true,
                    underline: const SizedBox(),
                    items: [
                      'Orange Money',
                      'Moov Money',
                      'Carte bancaire',
                      'Compte bancaire',
                    ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setSheetState(() => sheetMethodePaiement = val);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // ── Boutons d'action ──
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetCtx),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Annuler',
                            style: TextStyle(color: Colors.grey)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          try {
                            final parts = _nomController.text.trim().split(' ');
                            final firstName = parts.first;
                            final lastName = parts.skip(1).join(' ');

                            final updatedData = {
                              'first_name': firstName,
                              'last_name': lastName,
                              'phone': _telephoneController.text,
                              'address': _adresseController.text,
                              'payment_method': sheetMethodePaiement,
                            };

                            // ── Optimistic update (instantané) ──
                            if (mounted) {
                              setState(() {
                                _profileData = {
                                  ...?_profileData,
                                  ...updatedData,
                                };
                                _methodePaiement = sheetMethodePaiement;
                              });
                            }

                            Navigator.pop(sheetCtx);

                            // ── Persistance Supabase ──
                            await SupabaseService.updateProfile(updatedData);

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('✓ Profil mis à jour avec succès'),
                                  backgroundColor: Color(0xFF43A047),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                              // Rechargement en arrière-plan pour sync complète
                              _loadProfile();
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Erreur: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _blue,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'Enregistrer',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold),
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
      ),
    );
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
            color: Color(0xFF1A1A2E),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: _blue, size: 20),
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.grey),
            filled: true,
            fillColor: const Color(0xFFF5F7FA),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      ],
    );
  }

  // ─── Bottom sheet : changer de compte ─────────────────────────
  void _ouvrirChangerCompte() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Container(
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
            const Text('Changer de compte',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 6),
            const Text('Sélectionnez le type de compte',
                style: TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 20),

            // ── Acheteur ──
            _ligneCompte(
              icone: Icons.shopping_bag_outlined,
              label: 'Acheteur',
              description: 'Parcourir et acheter des produits',
              actif: false,
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const HomeAcheteurScreen()),
                );
              },
            ),
            const SizedBox(height: 10),

            // ── Livreur (actif) ──
            _ligneCompte(
              icone: Icons.delivery_dining,
              label: 'Livreur',
              description: 'Effectuer des livraisons',
              actif: true,
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(height: 10),

            // ── Vendeur ──
            _ligneCompte(
              icone: Icons.store_outlined,
              label: 'Vendeur',
              description: 'Gérer votre boutique',
              actif: false,
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const HomeVendeurScreen()),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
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
          color: actif ? _blue.withOpacity(0.08) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: actif ? _blue : Colors.grey.shade200,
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
                    ? _blue.withOpacity(0.15)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icone,
                  color: actif ? _blue : Colors.grey, size: 22),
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
                          color: actif ? _blue : const Color(0xFF1A1A2E))),
                  Text(description,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            if (actif)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _blue,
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
                  size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final badge = _badgeNiveau;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Photo de couverture + profil ──
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                // Icône retour
                Container(
                  height: 180,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF2979FF), Color(0xFF1565C0)],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: -20, right: -20,
                        child: Container(
                          width: 120, height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -10, left: 20,
                        child: Container(
                          width: 80, height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.08),
                          ),
                        ),
                      ),
                      // ── Bouton Changer de compte ──
                      Positioned(
                        top: 60, right: 20,
                        child: GestureDetector(
                          onTap: _ouvrirChangerCompte,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.4)),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.swap_horiz_rounded,
                                    color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Text('Changer',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: -45,
                  child: GestureDetector(
                    onTap: _pickAndUploadAvatar,
                    child: Stack(
                      children: [
                        Container(
                          width: 90, height: 90,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            color: const Color(0xFFE0E0E0),
                          ),
                          child: CircleAvatar(
                            backgroundColor: const Color(0xFFE0E0E0),
                            backgroundImage: _profileData?['avatar_url'] != null 
                              ? NetworkImage(_profileData!['avatar_url']) 
                              : (goDeliverState.currentUserAvatarBase64 != null 
                                  ? MemoryImage(base64Decode(goDeliverState.currentUserAvatarBase64!))
                                  : null) as ImageProvider?,
                            child: (_profileData?['avatar_url'] == null && goDeliverState.currentUserAvatarBase64 == null)
                              ? const Icon(Icons.person, size: 50, color: Colors.grey)
                              : null,
                          ),
                        ),
                        Positioned(
                          bottom: 0, right: 0,
                          child: Container(
                            width: 28, height: 28,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF2979FF),
                            ),
                            child: _isUploadingAvatar
                              ? const Padding(
                                  padding: EdgeInsets.all(6.0),
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.camera_alt,
                                  color: Colors.white, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 55),

            // ── Nom + email ──
            if (_isLoadingProfile)
              const CircularProgressIndicator()
            else
              Column(
                children: [
                  Text(
                    _profileData != null
                        ? '${_profileData!['first_name'] ?? ''} ${_profileData!['last_name'] ?? ''}'.trim()
                        : (goDeliverState.currentUserFullName ?? 'Madi Konaté'),
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _email ?? goDeliverState.currentUserEmail ?? 'madi.konate@gmail.com',
                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
            const SizedBox(height: 12),

            OutlinedButton(
              onPressed: _ouvrirModifierProfil,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF2979FF)),
                foregroundColor: const Color(0xFF2979FF),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 8),
              ),
              child: const Text('Modifier profil',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),

            const SizedBox(height: 20),

            // ── Badge de niveau ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    (badge['couleur'] as Color).withOpacity(0.15),
                    (badge['couleur'] as Color).withOpacity(0.05),
                  ]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: (badge['couleur'] as Color).withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 50, height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: badge['couleur'] as Color,
                          ),
                          child: Icon(badge['icon'] as IconData,
                              color: Colors.white, size: 26),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Niveau : ${badge['label']}',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: badge['couleur'] as Color)),
                              Text(badge['description'] as String,
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.grey)),
                              if (badge['prochainNiveau'] != null)
                                Text(
                                  'Encore ${badge['restant']} livraisons pour ${badge['prochainNiveau']}',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: badge['couleur'] as Color,
                                      fontWeight: FontWeight.w500),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Débutant',
                                style: TextStyle(
                                    fontSize: 10, color: Colors.grey)),
                            if (badge['prochainNiveau'] != null)
                              Text(badge['prochainNiveau'] as String,
                                  style: const TextStyle(
                                      fontSize: 10, color: Colors.grey)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: badge['progression'] as double,
                            backgroundColor: Colors.grey.shade200,
                            color: badge['couleur'] as Color,
                            minHeight: 8,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),









            // ── Disponibilité ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10, height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isAvailable
                            ? const Color(0xFF43A047)
                            : Colors.red,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isAvailable ? 'Disponible' : 'Occupé',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _isAvailable
                              ? const Color(0xFF43A047)
                              : Colors.red,
                        ),
                      ),
                    ),
                    Switch(
                      value: _isAvailable,
                      onChanged: (val) => goDeliverState.setAvailable(val),
                      activeColor: const Color(0xFF43A047),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            _buildSection(title: 'Paiement', items: [
              _buildMenuItem(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Solde',
                trailing: const Text('7 500 FCFA',
                    style: TextStyle(
                        color: _blue, fontWeight: FontWeight.bold)),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Détails du solde bientôt disponibles')),
                  );
                },
              ),
              _buildMenuItem(
                icon: Icons.history,
                label: 'Historique paiements',
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(
                        builder: (_) => HistoriquePaiementsScreen())),
              ),
              _buildMenuItem(
                  icon: Icons.credit_card,
                  label: 'Méthodes de paiement',
                  onTap: () => Navigator.push(context,
                     MaterialPageRoute(
                         builder: (_) => const TransfertArgentScreen())),
                     ),
            ]),

            const SizedBox(height: 12),

            _buildSection(title: 'Paramètres', items: [
              _buildMenuItem(
                icon: Icons.language,
                label: 'Langue',
                trailing: DropdownButton<String>(
                  value: _selectedLanguage,
                  underline: const SizedBox(),
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                  items: ['Français']
                      .map((e) =>
                          DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: null,
                ),
              ),
              _buildMenuItem(
                icon: Icons.palette_outlined,
                label: 'Thème',
                trailing: DropdownButton<String>(
                  value: _selectedTheme,
                  underline: const SizedBox(),
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                  items: ['Clair', 'Sombre']
                      .map((e) =>
                          DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (val) =>
                      setState(() => _selectedTheme = val!),
                ),
              ),
              _buildMenuItem(
                icon: Icons.notifications_outlined,
                label: 'Notifications',
                trailing: Switch(
                  value: _notificationsEnabled,
                  onChanged: (val) =>
                      setState(() => _notificationsEnabled = val),
                  activeColor: _blue,
                ),
              ),
              _buildMenuItem(
                  icon: Icons.headset_mic_outlined,
                  label: 'Contact support',
                  onTap: () {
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
            ]),

            const SizedBox(height: 12),

            _buildSection(title: 'Gestion livreur', items: [
              _buildMenuItem(
                  icon: Icons.map_outlined, 
                  label: 'Zone de livraison',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ZoneLivraisonScreen()),
                    );
                  },
              ),
              _buildMenuItem(
                icon: Icons.badge_outlined,
                label: 'Mes documents',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const KycVerificationScreen(),
                  ),
                ),
              ),

              _buildMenuItem(
                icon: Icons.query_stats_rounded,
                label: 'Mes statistiques',
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(
                        builder: (_) => const StatsLivreurScreen())),
              ),
            ]),

            const SizedBox(height: 12),

            // ── Déconnexion ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                          builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text('Déconnexion',
                      style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: _blue, size: 22),
        const SizedBox(height: 6),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Color(0xFF1A1A2E))),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    double? progress,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _blue, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A2E))),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(value,
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E))),
          const SizedBox(height: 6),
          if (progress != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                color: _blue,
              ),
            ),
            const SizedBox(height: 8),
            Text('Taux de livraison sur 100 %',
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 6),
          ],
          Text(subtitle,
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(width: 1, height: 40, color: Colors.grey.shade300);
  }

  Widget _buildSection(
      {required String title, required List<Widget> items}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 12),
            ...items,
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: const Color(0xFF555555)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 14, color: Color(0xFF1A1A2E))),
            ),
            trailing ??
                const Icon(Icons.chevron_right,
                    color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  // ─── Modifier Nom ─────────────────────────
  void _modifierNom() {
    final TextEditingController nomTempController = TextEditingController(text: _nomController.text);
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Modifier votre nom',
                style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                label: 'Nom complet',
                controller: nomTempController,
                icon: Icons.person_outline,
                hint: 'Votre nom complet',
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
                      child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          final parts = nomTempController.text.trim().split(' ');
                          final firstName = parts.first;
                          final lastName = parts.skip(1).join(' ');

                          final updatedData = {
                            'first_name': firstName,
                            'last_name': lastName,
                          };

                          if (mounted) {
                            setState(() {
                              _nomController.text = nomTempController.text;
                              _profileData = {
                                ...?_profileData,
                                ...updatedData,
                              };
                            });
                          }

                          Navigator.pop(context);
                          await SupabaseService.updateProfile(updatedData);

                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('✓ Nom mis à jour avec succès'),
                                backgroundColor: Color(0xFF43A047),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Erreur: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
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
            ],
          ),
        ),
      ),
    );
  }

  // ─── Modifier Téléphone ─────────────────────────
  void _modifierTelephone() {
    final TextEditingController telephoneTempController = TextEditingController(text: _telephoneController.text);
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Modifier votre téléphone',
                style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                label: 'Téléphone',
                controller: telephoneTempController,
                icon: Icons.phone_outlined,
                hint: '+226 XX XX XX XX',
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
                      child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          final updatedData = {
                            'phone': telephoneTempController.text,
                          };

                          if (mounted) {
                            setState(() {
                              _telephoneController.text = telephoneTempController.text;
                              _profileData = {
                                ...?_profileData,
                                ...updatedData,
                              };
                            });
                          }

                          Navigator.pop(context);
                          await SupabaseService.updateProfile(updatedData);

                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('✓ Téléphone mis à jour avec succès'),
                                backgroundColor: Color(0xFF43A047),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Erreur: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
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
            ],
          ),
        ),
      ),
    );
  }

  // ─── Modifier Email ─────────────────────────
  void _modifierEmail() {
    final TextEditingController emailTempController = TextEditingController(text: _emailController.text);
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Modifier votre email',
                style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                label: 'Email',
                controller: emailTempController,
                icon: Icons.email_outlined,
                hint: 'votre@email.com',
                keyboardType: TextInputType.emailAddress,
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
                      child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        if (mounted) {
                          setState(() {
                            _emailController.text = emailTempController.text;
                          });
                        }
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✓ Email mis à jour (lecture seule dans la base de données)'),
                            backgroundColor: Color(0xFF43A047),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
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
            ],
          ),
        ),
      ),
    );
  }

  // ─── Modifier Adresse ─────────────────────────
  void _modifierAdresse() {
    final TextEditingController adresseTempController = TextEditingController(text: _adresseController.text);
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Modifier votre adresse',
                style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                label: 'Adresse',
                controller: adresseTempController,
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
                      child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          final updatedData = {
                            'address': adresseTempController.text,
                          };

                          if (mounted) {
                            setState(() {
                              _adresseController.text = adresseTempController.text;
                              _profileData = {
                                ...?_profileData,
                                ...updatedData,
                              };
                            });
                          }

                          Navigator.pop(context);
                          await SupabaseService.updateProfile(updatedData);

                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('✓ Adresse mise à jour avec succès'),
                                backgroundColor: Color(0xFF43A047),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Erreur: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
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
            ],
          ),
        ),
      ),
    );
  }

  // ─── Modifier Méthode de Paiement ─────────────────────────
  void _modifierMethodePaiement() {
    String tempMethodePaiement = _methodePaiement;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Modifier méthode de paiement',
                  style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Méthode de paiement',
                  style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButton<String>(
                    value: tempMethodePaiement,
                    isExpanded: true,
                    underline: const SizedBox(),
                    items: [
                      'Orange Money',
                      'Moov Money',
                      'Carte bancaire',
                      'Compte bancaire',
                    ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setSheetState(() => tempMethodePaiement = val);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetCtx),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          try {
                            final updatedData = {
                              'payment_method': tempMethodePaiement,
                            };

                            if (mounted) {
                              setState(() {
                                _methodePaiement = tempMethodePaiement;
                                _profileData = {
                                  ...?_profileData,
                                  ...updatedData,
                                };
                              });
                            }

                            Navigator.pop(sheetCtx);
                            await SupabaseService.updateProfile(updatedData);

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('✓ Méthode de paiement mise à jour'),
                                  backgroundColor: Color(0xFF43A047),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Erreur: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _blue,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Modifier Type de Véhicule ─────────────────────────
  void _modifierTypeVehicule() {
    String tempTypeVehicule = _typeVehicule;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Modifier le type de véhicule',
                  style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Type de véhicule',
                  style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButton<String>(
                    value: tempTypeVehicule,
                    isExpanded: true,
                    underline: const SizedBox(),
                    items: [
                      'Moto',
                      'Vélo',
                      'Voiture',
                      'Scooter',
                      'À pied',
                    ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setSheetState(() => tempTypeVehicule = val);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetCtx),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          try {
                            final updatedData = {
                              'vehicle_type': tempTypeVehicule,
                            };

                            if (mounted) {
                              setState(() {
                                _typeVehicule = tempTypeVehicule;
                                _profileData = {
                                  ...?_profileData,
                                  ...updatedData,
                                };
                              });
                            }

                            Navigator.pop(sheetCtx);
                            await SupabaseService.updateProfile(updatedData);

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('✓ Type de véhicule mis à jour'),
                                  backgroundColor: Color(0xFF43A047),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Erreur: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _blue,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInformationRow({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onModify,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _blue, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: onModify,
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Modifier'),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF2979FF), width: 1.5),
            foregroundColor: const Color(0xFF2979FF),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }
}
