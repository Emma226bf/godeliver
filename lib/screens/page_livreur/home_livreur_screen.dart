import 'package:flutter/material.dart';
import 'profil_livreur_screen.dart';
import 'notification_livreur_screen.dart';
import 'cadeaux_screen.dart';
import '../chekete/historique_livraison_screen.dart';
import '../chekete/livraison_screen.dart';
import '../chekete/stats_livreur_screen.dart';
import 'demandes_livraison_screen.dart';
import 'acceptation_livraison_screen.dart';
import 'zone_livraison_screen.dart';
import '../chat_screen.dart';
import 'demandes_acceptees_screen.dart';
import '../../services/godeliver_state.dart';
import '../../services/supabase_service.dart';
import '../../services/greeting_helper.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../services/alert_media_service.dart';

class HomeLivreurScreen extends StatefulWidget {
  const HomeLivreurScreen({super.key});

  @override
  State<HomeLivreurScreen> createState() => _HomeLivreurScreenState();
}

class _HomeLivreurScreenState extends State<HomeLivreurScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  bool get _isAvailable => goDeliverState.isAvailable;

  // ── Getter dynamique connecté à l'état global ──
  int get _nouvellesDemandes => goDeliverState.demandesEnAttente.length;

  Map<String, dynamic>? _livreurProfile;
  bool _isLoadingProfile = true;

  // ── Historique réel des livraisons terminées ──
  // Remplace la liste factice codée en dur précédemment affichée ici.
  List<Map<String, dynamic>> _historiques = [];
  bool _isLoadingHistorique = true;

  int get _solde => (_livreurProfile?['wallet_balance'] as num?)?.toInt() ?? 0;

  Future<void> _fetchProfile() async {
    try {
      final profile = await SupabaseService.getProfile();
      final calculatedBalance = await SupabaseService.getWalletBalance();
      if (mounted) {
        setState(() {
          _livreurProfile = profile ?? {};
          final rawBalance = (profile?['wallet_balance'] as num?)?.toDouble() ?? 0.0;
          // Utiliser le max entre le solde du profil et le solde calculé des transactions
          // pour toujours afficher la valeur la plus à jour
          final bestBalance = rawBalance > calculatedBalance ? rawBalance : calculatedBalance;
          _livreurProfile!['wallet_balance'] = bestBalance;
          _isLoadingProfile = false;
        });
      }
    } catch (e) {
      print('Erreur fetchProfile: $e');
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  Future<void> _fetchHistorique() async {
    try {
      final data = await SupabaseService.fetchHistoriqueLivreur(
        limit: 3,
        statusList: const ['termine', 'livre'],
      );
      if (mounted) {
        setState(() {
          _historiques = data;
          _isLoadingHistorique = false;
        });
      }
    } catch (e) {
      print('Erreur fetchHistorique: $e');
      if (mounted) {
        setState(() {
          _isLoadingHistorique = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchProfile();
    _fetchHistorique();
    // ── Réinitialiser le stream Supabase Realtime filtré sur ce livreur ──
    // Doit être appelé ici (après authentification) et non dans le constructeur
    // du singleton, pour garantir que le userId est bien disponible.
    goDeliverState.reinitForLivreur();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
    // ── Écouter les nouvelles demandes de l'acheteur ──
    goDeliverState.addListener(_onNouvellesDemandes);
  }

  final Set<String> _shownOrderIds = {};
  bool _isShowingAcceptSheet = false;

  void _onNouvellesDemandes() {
    if (!mounted) return;
    setState(() {});

    // Déclenchement automatique de la fiche si une nouvelle demande en attente apparaît et qu'on est disponible
    if (_isAvailable && goDeliverState.demandesEnAttente.isNotEmpty && !_isShowingAcceptSheet) {
      final nouvelleDemande = goDeliverState.demandesEnAttente.first;
      
      if (!_shownOrderIds.contains(nouvelleDemande.id)) {
        _shownOrderIds.add(nouvelleDemande.id);
        _isShowingAcceptSheet = true;

        // ── Démarrer la sonnerie IMMÉDIATEMENT dès la détection ──
        // Cela fonctionne même si le livreur est sur un autre écran de l'app
        AlertMediaService.startAlert();
        
        AcceptationLivraisonScreen.show(
          context,
          orderId: nouvelleDemande.id,
          estGain: nouvelleDemande.fraisLivraison.toDouble(),
          distanceKm: 0.0, // Sera enrichi d'un calcul GPS dans une version future
          originName: nouvelleDemande.origineName,
          originAddress: nouvelleDemande.adresseDepart.isNotEmpty
              ? nouvelleDemande.adresseDepart
              : 'Point de départ',
          destinationName: nouvelleDemande.acheteurNom,
          destinationAddress: nouvelleDemande.adresseLivraison,
          packageDetails: nouvelleDemande.articles.join(', '),
        ).then((accepted) {
          _isShowingAcceptSheet = false;
          // Arrêter la sonnerie (au cas où AcceptationLivraisonScreen ne l'a pas fait)
          AlertMediaService.stopAlert();
          if (accepted == true) {
            goDeliverState.accepterDemande(nouvelleDemande.id);
            // Redirection automatique vers l'écran de livraison active
            if (context.mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const LivraisonScreen(ongletInitial: 2, hideHeaders: true), // onglet 'En cours'
                ),
              ).then((_) {
                if (mounted) {
                  _fetchProfile();
                  _fetchHistorique();
                }
              });
            }
          } else {
            goDeliverState.refuserDemande(nouvelleDemande.id, message: 'Expiré ou refusé');
          }
        });
      }
    }

  }

  @override
  void dispose() {
    _animController.dispose();
    goDeliverState.removeListener(_onNouvellesDemandes);
    super.dispose();
  }

  // ── LOGIQUE DE VERIFICATION D'IDENTITE ──
  Future<void> _handleAvailabilityChange(bool val) async {
    if (!val) {
      // Passer hors ligne ne nécessite pas de vérification
      goDeliverState.setAvailable(false);
      return;
    }

    // Récupérer le profil à jour pour être sûr de capter la demande de l'admin
    final currentProfile = await SupabaseService.getProfile();
    final requiresVerification = currentProfile?['requires_identity_verification'] == true;
    final driverId = currentProfile?['id'];
    
    print("=== DEBUG SELFIE ===");
    print("Driver ID: $driverId");
    print("Requires Verification: $requiresVerification");
    print("Current Profile Data: $currentProfile");
    print("====================");

    if (requiresVerification && driverId != null) {
      // Afficher une alerte expliquant pourquoi la caméra va s'ouvrir
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Vérification d'identité requise"),
          content: const Text("L'administrateur a demandé une vérification de votre identité. Prenez un selfie pour prouver que c'est bien vous et vous mettre en ligne."),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Annuler")),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Prendre Selfie")),
          ],
        ),
      );

      if (proceed != true) return;

      // Ouvrir la caméra
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 800,
        imageQuality: 85,
      );

      if (pickedFile == null) return; // Annulé

      // Afficher un dialogue de chargement
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const Center(child: CircularProgressIndicator()),
      );

      try {
        // URL du backend déployé sur Render
        const apiBaseUrl = String.fromEnvironment('API_URL', defaultValue: 'https://backend-godeliver.onrender.com');
        final uri = Uri.parse("$apiBaseUrl/api/verify-identity/$driverId");

        // Lire les bytes du fichier (compatible Android/iOS sans dart:io)
        final imageBytes = await pickedFile.readAsBytes();

        var request = http.MultipartRequest('POST', uri);
        request.files.add(http.MultipartFile.fromBytes(
          'live_photo',
          imageBytes,
          filename: 'selfie.jpg',
        ));

        var response = await request.send();
        final responseData = await response.stream.bytesToString();
        final jsonResponse = jsonDecode(responseData);

        Navigator.pop(context); // Fermer le chargement

        if (response.statusCode == 200 && jsonResponse['status'] == 'success') {
          // Mise à jour de la DB locale (le backend l'a déjà fait côté serveur)
          setState(() {
            _livreurProfile?['requires_identity_verification'] = false;
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Vérification réussie ! Vous êtes en ligne.'), backgroundColor: Colors.green),
          );
          goDeliverState.setAvailable(true);
        } else {
          // Échec
          final msg = jsonResponse['message'] ?? jsonResponse['detail'] ?? 'Erreur inconnue';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), backgroundColor: Colors.red),
          );
        }
      } catch (e) {
        Navigator.pop(context); // Fermer le chargement
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur de connexion au serveur de vérification: $e"), backgroundColor: Colors.red),
        );
      }
    } else {
      // Pas de vérification requise
      goDeliverState.setAvailable(val);
    }
  }

  void _ouvrirPortefeuille() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Mon Portefeuille',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Solde disponible : $_solde FCFA',
              style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      _ouvrirRecharge();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF43A047,
                            ).withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Recharger',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Ajouter des fonds',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 11,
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
                    onTap: () {
                      Navigator.pop(context);
                      _ouvrirRetrait();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF2196F3,
                            ).withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_upward_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Retirer',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Vers mobile money',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _ouvrirRecharge() {
    final TextEditingController montantCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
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
                    color: const Color(0xFF43A047),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Recharger mon compte',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F7FB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD1D5DB)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.phone_android_rounded,
                      color: Colors.orange,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Orange Money',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                      Text(
                        '56891214',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.orange,
                    size: 20,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: montantCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'Montant à recharger (FCFA)',
                hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                prefixIcon: const Icon(
                  Icons.attach_money_rounded,
                  color: Color(0xFF43A047),
                ),
                filled: true,
                fillColor: const Color(0xFFF4F7FB),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF43A047),
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('✅ Demande de recharge envoyée !'),
                      backgroundColor: const Color(0xFF43A047),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF43A047),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Confirmer la recharge',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Liste des opérateurs mobile money proposés au retrait ──
  static const List<Map<String, String>> _operateursMobileMoney = [
    {'value': 'orange_money', 'label': 'Orange Money'},
    {'value': 'moov_money', 'label': 'Moov Money'},
    {'value': 'telecel_money', 'label': 'Télécel Money'},
    {'value': 'wave', 'label': 'Wave'},
    {'value': 'sank_money', 'label': 'Sank Money'},
    {'value': 'coris_money', 'label': 'Coris Money'},
  ];

  // ── "Retirer" — corrigé : formulaire réel avec choix de l'opérateur,
  // numéro pré-rempli (modifiable) et enregistrement d'une vraie demande
  // de retrait via SupabaseService.createWithdrawalRequest(). ──
  void _ouvrirRetrait() {
    final TextEditingController montantCtrl = TextEditingController();
    final TextEditingController numeroCtrl = TextEditingController(
      text: (_livreurProfile?['phone'] as String?) ?? '',
    );
    String operateurSelectionne = _operateursMobileMoney.first['value']!;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            Future<void> soumettre() async {
              final montant = double.tryParse(montantCtrl.text.trim());
              final numero = numeroCtrl.text.trim();

              if (montant == null || montant <= 0) {
                ScaffoldMessenger.of(sheetCtx).showSnackBar(
                  const SnackBar(
                    content: Text('Veuillez saisir un montant valide'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              if (montant > _solde) {
                ScaffoldMessenger.of(sheetCtx).showSnackBar(
                  const SnackBar(
                    content: Text('Montant supérieur au solde disponible'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              if (numero.isEmpty) {
                ScaffoldMessenger.of(sheetCtx).showSnackBar(
                  const SnackBar(
                    content: Text('Veuillez saisir un numéro de compte'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              setModalState(() => isSubmitting = true);
              try {
                await SupabaseService.createWithdrawalRequest(
                  montant: montant,
                  operateur: operateurSelectionne,
                  numeroCompte: numero,
                );
                if (!sheetCtx.mounted) return;
                Navigator.pop(sheetCtx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✅ Demande de retrait envoyée !'),
                    backgroundColor: Color(0xFF2196F3),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              } catch (e) {
                setModalState(() => isSubmitting = false);
                ScaffoldMessenger.of(sheetCtx).showSnackBar(
                  SnackBar(
                    content: Text('Erreur lors de la demande : $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
              ),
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
                            colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Retirer des fonds',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Solde disponible : $_solde FCFA',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 20),

                  // ── Sélecteur d'opérateur mobile money ──
                  const Text(
                    'Opérateur mobile money',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F7FB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD1D5DB)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: operateurSelectionne,
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        items: _operateursMobileMoney
                            .map(
                              (op) => DropdownMenuItem<String>(
                                value: op['value'],
                                child: Text(
                                  op['label']!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF1A1A2E),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => operateurSelectionne = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Numéro de compte (pré-rempli, modifiable) ──
                  const Text(
                    'Numéro de compte',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: numeroCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: 'Numéro mobile money',
                      hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      prefixIcon: const Icon(
                        Icons.phone_android_rounded,
                        color: Colors.orange,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF4F7FB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFF2196F3),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pré-rempli avec votre numéro de profil — modifiable si vous souhaitez retirer vers un autre compte.',
                    style: TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
                  ),
                  const SizedBox(height: 16),

                  // ── Montant ──
                  const Text(
                    'Montant',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: montantCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Montant à retirer (FCFA)',
                      hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      prefixIcon: const Icon(
                        Icons.attach_money_rounded,
                        color: Color(0xFF2196F3),
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF4F7FB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFF2196F3),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSubmitting ? null : soumettre,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2196F3),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Confirmer le retrait',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _ouvrirPlus() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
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
            const Text(
              'Plus d\'options',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 16),
            _optionItem(
              Icons.map_rounded,
              'Carte GPS',
              'Voir les zones de livraison',
              const Color(0xFF2196F3),
              () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ZoneLivraisonScreen(),
                  ),
                ).then((_) {
                  if (mounted) {
                    _fetchProfile();
                    _fetchHistorique();
                  }
                });
              },
            ),
            _optionItem(
              Icons.bar_chart_rounded,
              'Statistiques',
              'Vos performances du mois',
              const Color(0xFF7C4DFF),
              () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const StatsLivreurScreen(),
                  ),
                ).then((_) {
                  if (mounted) {
                    _fetchProfile();
                    _fetchHistorique();
                  }
                });
              },
            ),
            _optionItem(
              Icons.support_agent_rounded,
              'Support',
              'Contacter l\'assistance GoDeliver',
              const Color(0xFF00BFA5),
              () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ChatScreen(
                      nomInterlocuteur: 'Support GoDeliver',
                      interlocuteurDisponible: true,
                      interlocuteurId: null, // null = conversation admin
                      roleInterlocuteur: 'Assistance',
                    ),
                  ),
                ).then((_) {
                  if (mounted) {
                    _fetchProfile();
                    _fetchHistorique();
                  }
                });
              },
            ),
            _optionItem(
              Icons.settings_rounded,
              'Paramètres',
              'Gérer votre compte',
              const Color(0xFF9CA3AF),
              () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProfilLivreurScreen(),
                  ),
                ).then((_) {
                  if (mounted) {
                    _fetchProfile();
                    _fetchHistorique();
                  }
                });
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _ouvrirTableauDeBord() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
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
                      colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.dashboard_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Tableau de bord',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _statCard(
                  '$_solde',
                  'FCFA',
                  'Solde',
                  Icons.account_balance_wallet_rounded,
                  const Color(0xFF2196F3),
                ),
                const SizedBox(width: 12),
                _statCard(
                  '3',
                  'livraisons',
                  'Aujourd\'hui',
                  Icons.delivery_dining_rounded,
                  const Color(0xFF00BFA5),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _statCard(
                  '1',
                  'en cours',
                  'Active',
                  Icons.sync_rounded,
                  const Color(0xFF7C4DFF),
                ),
                const SizedBox(width: 12),
                _statCard(
                  '4.8',
                  '/ 5',
                  'Note',
                  Icons.star_rounded,
                  const Color(0xFFFFB300),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Objectif journalier',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    Text(
                      '$_solde / 15 000 FCFA',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: const LinearProgressIndicator(
                    value: 0.5,
                    minHeight: 10,
                    backgroundColor: Color(0xFFE0E0E0),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Color(0xFF2196F3),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '50% de l\'objectif atteint 🎯',
                  style: TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _statCard(
    String value,
    String unit,
    String label,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: value,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: color,
                        ),
                      ),
                      TextSpan(
                        text: ' $unit',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _optionItem(
    IconData icon,
    String titre,
    String sousTitre,
    Color couleur,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: couleur.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: couleur.withValues(alpha: 0.15)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: couleur.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: couleur, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  Text(
                    sousTitre,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: couleur),
          ],
        ),
      ),
    );
  }

  Widget _decorCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ── AnimatedBuilder pour réagir aux changements de goDeliverState ──
    return AnimatedBuilder(
      animation: goDeliverState,
      builder: (context, _) {
        return Scaffold(
          bottomNavigationBar: BottomAppBar(
            color: Colors.white.withValues(alpha: 0.92),
            elevation: 10,
            shape: const CircularNotchedRectangle(),
            notchMargin: 8,
            child: SizedBox(
              height: 60,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(Icons.home_rounded, 'Home', true, () {}),
                  // ── Bouton Livraison → LivraisonScreen ──
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LivraisonScreen(),
                      ),
                    ).then((_) {
                      if (mounted) {
                        _fetchProfile();
                        _fetchHistorique();
                      }
                    }),
                    behavior: HitTestBehavior.opaque,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(
                              Icons.delivery_dining,
                              color: Color(0xFF9CA3AF),
                              size: 24,
                            ),
                            Text(
                              'Livraison',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF9CA3AF),
                              ),
                            ),
                          ],
                        ),
                        if (_nouvellesDemandes > 0)
                          Positioned(
                            top: -4,
                            right: -8,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$_nouvellesDemandes',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 48),
                  _buildNavItem(Icons.history, 'Historique', false, () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HistoriqueLivraisonScreen(),
                      ),
                    ).then((_) {
                      if (mounted) {
                        _fetchProfile();
                        _fetchHistorique();
                      }
                    });
                  }),
                  _buildNavItem(Icons.person_outline, 'Profil', false, () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ProfilLivreurScreen(),
                      ),
                    ).then((_) {
                      if (mounted) {
                        _fetchProfile();
                        _fetchHistorique();
                      }
                    });
                  }, isProfileTab: true),
                ],
              ),
            ),
          ),

          floatingActionButton: GestureDetector(
            onTap: _ouvrirTableauDeBord,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2196F3).withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.dashboard_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,

          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFEDF6FB),
                  Color(0xFFE8F5F0),
                  Color(0xFFF7FBFF),
                  Color(0xFFEAF7F0),
                ],
                stops: [0.0, 0.35, 0.65, 1.0],
              ),
            ),
            child: SafeArea(
              child: Stack(
                children: [
                  Positioned(
                    top: -60,
                    left: -80,
                    child: _decorCircle(
                      220,
                      const Color(0xFFB2E8D5).withValues(alpha: 0.35),
                    ),
                  ),
                  Positioned(
                    bottom: -40,
                    right: -60,
                    child: _decorCircle(
                      180,
                      const Color(0xFFB3D9F5).withValues(alpha: 0.3),
                    ),
                  ),
                  Positioned(
                    top: 100,
                    right: -50,
                    child: _decorCircle(
                      130,
                      const Color(0xFFC8F0E0).withValues(alpha: 0.25),
                    ),
                  ),
                  FadeTransition(
                    opacity: _fadeAnim,
                    child: SlideTransition(
                      position: _slideAnim,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Header (Logo + Cadeaux + Notifications) ──
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Logo GoDeliver
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Image.asset(
                                      'assets/logo_scooter.png',
                                      height: 50,
                                      fit: BoxFit.contain,
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(top: 14),
                                      child: ShaderMask(
                                        shaderCallback: (bounds) => const LinearGradient(
                                          colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                                        ).createShader(bounds),
                                        child: const Text(
                                          'GoDeliver',
                                          style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                // Boutons droite
                                Expanded(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      // Ouagadougou
                                      Flexible(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE8F5F0),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: const [
                                              Icon(
                                                Icons.location_on,
                                                color: Color(0xFF00BFA5),
                                                size: 16,
                                              ),
                                              SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  'Ouagadougou',
                                                  style: TextStyle(
                                                    color: Color(0xFF00BFA5),
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 12,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              SizedBox(width: 2),
                                              Icon(
                                                Icons.keyboard_arrow_down_rounded,
                                                color: Color(0xFF00BFA5),
                                                size: 16,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      // Cadeaux
                                      Flexible(
                                        child: GestureDetector(
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => const CadeauxScreen(),
                                            ),
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  Color(0xFFE8F5F0),
                                                  Color(0xFFF7FBFF),
                                                ],
                                              ),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: const [
                                                Icon(
                                                  Icons.card_giftcard,
                                                  color: Color(0xFF00BFA5),
                                                  size: 16,
                                                ),
                                                SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(
                                                    'Cadeaux',
                                                    style: TextStyle(
                                                      color: Color(0xFF00BFA5),
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 12,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                    // Notifications
                                    GestureDetector(
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const NotificationLivreurScreen(),
                                        ),
                                      ),
                                      child: Stack(
                                        children: [
                                          const Icon(
                                            Icons.notifications_outlined,
                                            size: 28,
                                            color: Color(0xFF1A1A2E),
                                          ),
                                          Positioned(
                                            right: 0,
                                            top: 0,
                                            child: Container(
                                              width: 8,
                                              height: 8,
                                              decoration: const BoxDecoration(
                                                color: Colors.red,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                            const SizedBox(height: 10),

                            // ── Message de salutation (selon l'heure) ──
                            // Affiché juste sous le logo, avant la carte
                            // solde. Le prénom vient du profil livreur
                            // déjà chargé ; si le profil n'est pas encore
                            // disponible, seule la salutation s'affiche
                            // (voir GreetingHelper.buildGreetingWidget).
                            GreetingHelper.buildGreetingWidget(
                              _livreurProfile?['first_name'] as String?,
                            ),

                            const SizedBox(height: 16),

                            // ── Carte solde ──
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF2196F3),
                                    Color(0xFF00BFA5),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.blue.withValues(alpha: 0.07),
                                    blurRadius: 30,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isLoadingProfile
                                        ? 'Chargement...'
                                        : '${_livreurProfile?['first_name'] ?? 'Livreur'} ${_livreurProfile?['last_name'] ?? ''}',
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'Orange money: ${_livreurProfile?['phone'] ?? 'Non défini'}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '$_solde FCFA',
                                        style: const TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      ElevatedButton.icon(
                                        onPressed: _ouvrirPortefeuille,
                                        icon: const Icon(
                                          Icons.account_balance_wallet_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                        label: const Text(
                                          'Gérer',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.black
                                              .withValues(alpha: 0.2),
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 10,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // ── Disponibilité ──
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: _isAvailable
                                    ? const Color(
                                        0xFF43A047,
                                      ).withValues(alpha: 0.1)
                                    : Colors.red.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _isAvailable
                                      ? const Color(
                                          0xFF43A047,
                                        ).withValues(alpha: 0.3)
                                      : Colors.red.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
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
                                      _isAvailable
                                          ? '🟢 Disponible pour les livraisons'
                                          : '🔴 Indisponible',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: _isAvailable
                                            ? const Color(0xFF43A047)
                                            : Colors.red,
                                      ),
                                    ),
                                  ),
                                  Switch(
                                    value: _isAvailable,
                                    onChanged: (val) => _handleAvailabilityChange(val),
                                    activeColor: const Color(0xFF43A047),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // ── Section de test : Simulation de réception d'une livraison ──
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E293B), // Fond sombre premium
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF10B981).withValues(alpha:0.15),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.notifications_active_rounded,
                                          color: Color(0xFF10B981),
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      const Text(
                                        'Simuler une livraison',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Affiche la fiche d\'acceptation avec compte à rebours, vibration et sonnerie.',
                                    style: TextStyle(
                                      color: Color(0xFF94A3B8), // Slate 400
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        AcceptationLivraisonScreen.show(
                                          context,
                                          orderId: 'DEMO_123',
                                          estGain: 2500,
                                          distanceKm: 4.2,
                                          originName: 'Restaurant KFC',
                                          originAddress: 'Avenue de l\'Indépendance',
                                          destinationName: 'Client',
                                          destinationAddress: 'Ouaga 2000',
                                          packageDetails: '1x Menu Poulet 12 pièces',
                                        ).then((accepted) {
                                          if (!context.mounted) return;
                                          if (accepted == true) {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => const LivraisonScreen(ongletInitial: 2, hideHeaders: true),
                                              ),
                                            );
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(
                                                content: Text('Proposition d\'achat acceptée ! 🎉'),
                                                backgroundColor: Color(0xFF10B981),
                                              ),
                                            );
                                          } else {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(
                                                content: Text('Proposition expirée ou déclinée 🛑'),
                                                backgroundColor: Color(0xFFEF4444),
                                              ),
                                            );
                                          }
                                        });
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF2196F3),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                      ),
                                      child: const Text(
                                        'LANCER LE TEST',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // ── Badge nouvelles demandes → DemandesLivraisonScreen ──
                            if (_nouvellesDemandes > 0)
                              GestureDetector(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const LivraisonScreen(ongletInitial: 1),
                                  ),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.orange.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: Colors.orange,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '$_nouvellesDemandes',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Nouvelles demandes !',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                                color: Color(0xFF1A1A2E),
                                              ),
                                            ),
                                            Text(
                                              'Appuyez pour voir et répondre',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.arrow_forward_ios,
                                        size: 14,
                                        color: Colors.orange,
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            if (_nouvellesDemandes > 0)
                              const SizedBox(height: 16),

                            const SizedBox(height: 24),

                            // ── Boutons d'action ──
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildActionButton(
                                  Icons.sync_rounded,
                                  'En cours',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const LivraisonScreen(
                                        ongletInitial: 2,
                                        hideHeaders: true,
                                      ),
                                    ),
                                  ).then((_) {
                                    if (mounted) {
                                      _fetchProfile();
                                      _fetchHistorique();
                                    }
                                  }),
                                ),
                                _buildActionButton(
                                  Icons.task_alt_rounded,
                                  'Acceptées',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const DemandesAccepteesScreen(),
                                    ),
                                  ).then((_) {
                                    if (mounted) {
                                      _fetchProfile();
                                      _fetchHistorique();
                                    }
                                  }),
                                ),
                                _buildActionButton(
                                  Icons.account_balance_wallet_outlined,
                                  'Retirer',
                                  onTap: _ouvrirRetrait,
                                ),
                                _buildActionButton(
                                  Icons.more_horiz,
                                  'Plus',
                                  onTap: _ouvrirPlus,
                                ),
                              ],
                            ),

                            const SizedBox(height: 28),

                            // ── Historiques (données réelles) ──
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Historiques',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A1A2E),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const HistoriqueLivraisonScreen(),
                                    ),
                                  ).then((_) {
                                    if (mounted) {
                                      _fetchProfile();
                                      _fetchHistorique();
                                    }
                                  }),
                                  child: const Text(
                                    'Tout voir',
                                    style: TextStyle(
                                      color: Color(0xFF2196F3),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (_isLoadingHistorique)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 24),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (_historiques.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 24,
                                ),
                                child: const Center(
                                  child: Text(
                                    'Aucune livraison terminée pour le moment',
                                    style: TextStyle(
                                      color: Color(0xFF6B7280),
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              )
                            else
                              ..._historiques
                                  .map((item) => _buildHistoriqueItem(item))
                                  .toList(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionButton(
    IconData icon,
    String label, {
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withValues(alpha: 0.07),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Icon(icon, color: const Color(0xFF1A1A2E), size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
        ],
      ),
    );
  }

  // ── Extraction du montant réel de la livraison (Supabase) ──
  String _formatMontantHistorique(dynamic rawMontant) {
    final num? montant = rawMontant is num
        ? rawMontant
        : num.tryParse(rawMontant?.toString() ?? '');
    if (montant == null) return '+0';
    return '+${montant.toInt()}';
  }

  // ── Formatage de la date de livraison réelle ──
  String _formatDateHistorique(Map<String, dynamic> item) {
    final raw = item['date_livraison'] ?? item['created_at'];
    if (raw == null) return '';
    try {
      final dt = DateTime.parse(raw.toString()).toLocal();
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}  $h:$m';
    } catch (_) {
      return raw.toString();
    }
  }

  // ── Corrigé : affiche maintenant une vraie ligne de livraison venant
  // de Supabase (via fetchHistoriqueLivreur) au lieu des données factices
  // codées en dur. ⚠️ Les noms de colonnes utilisés ici (nature_colis,
  // montant, statut, date_livraison/created_at, acheteur) sont une
  // meilleure estimation basée sur le reste du code — à ajuster si le
  // schéma réel de la table `livraisons` diffère. ──
  Widget _buildHistoriqueItem(Map<String, dynamic> item) {
    final acheteur = item['acheteur'] as Map<String, dynamic>?;
    final nomAcheteur = acheteur != null
        ? '${acheteur['first_name'] ?? ''} ${acheteur['last_name'] ?? ''}'
            .trim()
        : '';
    final natureColis = item['nature_colis'] as String?;
    final titre = (natureColis != null && natureColis.isNotEmpty)
        ? natureColis
        : (nomAcheteur.isNotEmpty ? 'Livraison • $nomAcheteur' : 'Livraison');

    final statutBrut = item['statut']?.toString() ?? '';
    final statutLabel =
        (statutBrut == 'termine' || statutBrut == 'livre') ? 'Payé' : statutBrut;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.07),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5F0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: Color(0xFF00BFA5),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatDateHistorique(item),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatMontantHistorique(item['montant']),
                style: const TextStyle(
                  color: Color(0xFF00BFA5),
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                statutLabel,
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    String label,
    bool isActive,
    VoidCallback onTap, {
    bool isProfileTab = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // L'onglet "Profil" affiche l'avatar du livreur (photo ou
          // initiales) à la place de l'icône générique "personne".
          if (isProfileTab)
            GreetingHelper.buildProfileAvatar(
              avatarUrl: _livreurProfile?['avatar_url'] as String?,
              prenom: _livreurProfile?['first_name'] as String?,
              nom: _livreurProfile?['last_name'] as String?,
              size: 27,
              selected: isActive,
            )
          else
            Icon(
              icon,
              color: isActive ? const Color(0xFF2196F3) : const Color(0xFF9CA3AF),
              size: 24,
            ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isActive ? const Color(0xFF2196F3) : const Color(0xFF9CA3AF),
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
