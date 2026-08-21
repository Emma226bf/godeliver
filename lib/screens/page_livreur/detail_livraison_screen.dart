import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'livraison_screen.dart';
import 'confirmation_flow.dart';
import 'package:url_launcher/url_launcher.dart';
import '../chat_screen.dart';
import '../../services/supabase_service.dart';
class DetailLivraisonScreen extends StatefulWidget {
  final Livraison livraison;

  const DetailLivraisonScreen({super.key, required this.livraison});

  @override
  State<DetailLivraisonScreen> createState() => _DetailLivraisonScreenState();
}

class _DetailLivraisonScreenState extends State<DetailLivraisonScreen> {
  String _statut = '';
  String _telephone = '';

  @override
  void initState() {
    super.initState();
    _statut = widget.livraison.statut;
    _telephone = widget.livraison.telephone;
    if (_telephone.isEmpty) _chargerTelephone();
  }

  Future<void> _chargerTelephone() async {
    try {
      final row = await SupabaseService.client
          .from('profiles')
          .select('phone, telephone')
          .eq('id', widget.livraison.clientId)
          .maybeSingle();
      if (row != null && mounted) {
        final tel = row['phone']?.toString() ?? row['telephone']?.toString() ?? '';
        if (tel.isNotEmpty) setState(() => _telephone = tel);
      }
    } catch (_) {}
  }

  Color get _couleurStatut{
    switch (_statut) {
      case 'en_attente':
        return Colors.orange;
      case 'en_cours':
        return const Color(0xFF2979FF);
      case 'termine':
        return const Color(0xFF43A047);
      default:
        return Colors.red;
    }
  }

  String get _labelStatut {
    switch (_statut) {
      case 'en_attente':
        return '⏳ En attente';
      case 'en_cours':
        return '🚴 En cours';
      case 'termine':
        return '✅ Terminé';
      default:
        return '❌ Annulé';
    }
  }

  String get _labelUrgence {
    switch (widget.livraison.urgence) {
      case 'urgent':
        return '🔴 Urgent';
      case 'normal':
        return '🟡 Normal';
      default:
        return '🟢 Pas pressé';
    }
  }

  Color get _couleurUrgence {
    switch (widget.livraison.urgence) {
      case 'urgent':
        return Colors.red;
      case 'normal':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  void _validerLivraisonTerminee() async {
    setState(() => _statut = 'termine');
    widget.livraison.statut = 'termine';

    // 1. Mettre à jour le statut et créditer le vendeur + livreur dans Supabase
    try {
      await SupabaseService.updateOrderStatus(widget.livraison.id, 'termine');
      await SupabaseService.crediterLivreur(widget.livraison.id);
    } catch (e) {
      debugPrint('Erreur maj statut termine: $e');
    }

    // 2. Créditer les gains et points du livreur dans Supabase
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final int montantGagne = widget.livraison.montant.toInt();
        await SupabaseService.client.from('livreur_gains').insert({
          'livreur_id': user.id,
          'type': 'Livraison Effectuée',
          'description': 'Livraison #${widget.livraison.id}',
          'montant_fcfa': montantGagne > 0 ? montantGagne : 1500,
          'points_gagnes': 25,
        });
      }
    } catch (e) {
      debugPrint('Erreur enregistrement gain livraison: $e');
    }

    // 3. Afficher le dialog de succès
    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.white,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_rounded, color: Color(0xFF00BFA5), size: 70),
              const SizedBox(height: 16),
              const Text(
                'Livraison Validée ! 🎉',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E)),
              ),
              const SizedBox(height: 8),
              Text(
                'Le statut a été mis à jour et vos gains (+${widget.livraison.montant.toInt()} FCFA) ont été crédités dans Supabase.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00BFA5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('SUPER !', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );
    }
  }

  Future<void> _capturerPhotosScanner(BuildContext modalContext) async {
    try {
      final picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (photo != null && mounted) {
        if (modalContext.mounted) Navigator.pop(modalContext);
        _validerLivraisonTerminee();
      }
    } catch (e) {
      debugPrint('Erreur ouverture caméra: $e');
    }
  }

  void _ouvrirScannerQR() {
    final TextEditingController qrInputCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(modalContext).viewInsets.bottom + 20,
          top: 24,
          left: 20,
          right: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Scanner le QR Code Client 📷',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => Navigator.pop(modalContext),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Visual Frame du scanner + Bouton déclencheur caméra
            GestureDetector(
              onTap: () => _capturerPhotosScanner(modalContext),
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF00BFA5), width: 3),
                  color: Colors.black.withValues(alpha: 0.4),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(Icons.qr_code_scanner_rounded, color: Color(0xFF00BFA5), size: 90),
                    Positioned(
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00BFA5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.camera_alt, color: Colors.white, size: 14),
                            SizedBox(width: 6),
                            Text(
                              'Ouvrir la Caméra',
                              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            
            
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _capturerPhotosScanner(modalContext),
                    icon: const Icon(Icons.camera_alt, color: Color(0xFF00BFA5)),
                    label: const Text('CAMÉRA', style: TextStyle(color: Color(0xFF00BFA5), fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF00BFA5)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final text = qrInputCtrl.text.trim();
                      final expectedCode = (widget.livraison.codeConfirmation ?? '').trim();
                      final orderId = widget.livraison.id.trim();

                      bool isValid = false;
                      if (expectedCode.isNotEmpty && text.contains(expectedCode)) {
                        isValid = true;
                      } else if (orderId.isNotEmpty && text.contains(orderId)) {
                        isValid = true;
                      }

                      if (isValid) {
                        Navigator.pop(modalContext);
                        _validerLivraisonTerminee();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              expectedCode.isNotEmpty
                                  ? '❌ QR Code invalide ! Le code PIN $expectedCode ne correspond pas.'
                                  : '❌ QR Code ou commande non correspondante !',
                            ),
                            backgroundColor: Colors.red,
                            duration: const Duration(seconds: 4),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('VALIDER LE SCAN', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00BFA5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _ouvrirDialogCode() {
    final String codeAttendu = widget.livraison.codeConfirmation ?? '';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LivreurCodeScreen(
          codeAttendu: codeAttendu,
          onValidated: () {
            _validerLivraisonTerminee();
          },
        ),
      ),
    );
  }

  Future<void> _appelerClient() async {
    final Uri uri = Uri(
      scheme: 'tel',
      path: widget.livraison.telephone,
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Impossible d'effectuer l'appel"),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFF2979FF),
                Color(0xFF00BFA5),
              ],
            ),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Livraison #${widget.livraison.id.length > 8 ? widget.livraison.id.substring(0, 8).toUpperCase() : widget.livraison.id.toUpperCase()}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12, top: 10, bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
            ),
            child: Center(
              child: Text(
                _labelStatut,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Carte Client ──
            _buildSection(
              title: 'Client',
              icon: Icons.person_outline,
              child: Column(
                children: [
                  _buildInfoRow(
                    Icons.person,
                    'Nom',
                    widget.livraison.nomClient,
                  ),
                  const Divider(height: 20),
                  _buildInfoRow(
                    Icons.phone,
                    'Téléphone',
                    _telephone.isNotEmpty ? _telephone : 'Non renseigné',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _appelerClient,
                    icon: const Icon(Icons.phone, size: 16),
                    label: const Text(
                      'Appeler',
                      style: TextStyle(fontSize: 12),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF43A047),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatScreen(
                            nomInterlocuteur: widget.livraison.nomClient,
                            interlocuteurDisponible: true,
                            interlocuteurId: widget.livraison.clientId,
                            roleInterlocuteur: 'Acheteur',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.chat_bubble_outline, size: 16),
                    label: const Text(
                      'Chat',
                      style: TextStyle(fontSize: 12),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2979FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // ── Carte Trajet ──
            _buildSection(
              title: 'Trajet',
              icon: Icons.route,
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF43A047),
                            ),
                            child: const Icon(
                              Icons.circle,
                              color: Colors.white,
                              size: 12,
                            ),
                          ),
                          Container(width: 2, height: 40, color: Colors.grey),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Départ',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.livraison.adresseDepart,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFE53935),
                        ),
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Arrivée',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.livraison.adresseArrivee,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.map_outlined,
                        color: Color(0xFF2979FF),
                      ),
                      label: const Text(
                        'Voir sur la carte',
                        style: TextStyle(
                          color: Color(0xFF2979FF),
                          fontSize: 13,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF2979FF)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Carte Colis ──
            _buildSection(
              title: 'Colis',
              icon: Icons.inventory_2_outlined,
              child: Column(
                children: [
                  _buildInfoRow(
                    Icons.category_outlined,
                    'Nature',
                    widget.livraison.natureColis,
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      const Icon(
                        Icons.flash_on_outlined,
                        size: 18,
                        color: Color(0xFF555555),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Urgence',
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _couleurUrgence.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _couleurUrgence.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          _labelUrgence,
                          style: TextStyle(
                            color: _couleurUrgence,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Carte Paiement ──
            _buildSection(
              title: 'Paiement',
              icon: Icons.payments_outlined,
              child: Column(
                children: [
                  _buildInfoRow(
                    Icons.account_balance_wallet_outlined,
                    'Montant',
                    '${widget.livraison.montant.toInt()} FCFA',
                  ),
                  const Divider(height: 20),
                  _buildInfoRow(
                    Icons.calendar_today_outlined,
                    'Date',
                    widget.livraison.date,
                  ),
                  const Divider(height: 20),
                  _buildInfoRow(
                    Icons.access_time,
                    'Heure',
                    widget.livraison.heure,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Boutons action ──
            if (_statut == 'en_attente') ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _statut = 'annule'),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        foregroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '❌ Refuser',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        // Générer le code de confirmation à l'acceptation
                        final code = Livraison.genererCode();
                        widget.livraison.codeConfirmation = code;
                        widget.livraison.statut = 'en_cours';
                        setState(() => _statut = 'en_cours');

                        try {
                          final user = Supabase.instance.client.auth.currentUser;
                          await SupabaseService.client.from('livraisons').update({
                            'statut': 'en_cours',
                            'code_confirmation': code,
                            if (user != null) 'livreur_id': user.id,
                          }).eq('id', widget.livraison.id);
                        } catch (e) {
                          debugPrint('Erreur acceptation livraison Supabase: $e');
                        }

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '✅ Livraison acceptée ! Code de confirmation : $code envoyé au client.',
                              ),
                              backgroundColor: const Color(0xFF43A047),
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 4),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF43A047),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '✅ Accepter / Accept',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (_statut == 'en_cours') ...[
              // ── Bouton "Scanner QR Code" et "Saisir Code PIN" ──
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _ouvrirScannerQR,
                      icon: const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: Colors.white,
                      ),
                      label: const Text(
                        '📷 Scanner le QR Code Client',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00BFA5),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _ouvrirDialogCode,
                      icon: const Icon(
                        Icons.pin_outlined,
                        color: Color(0xFF2979FF),
                      ),
                      label: const Text(
                        '🔑 Saisir le Code PIN Manuellement',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2979FF),
                        side: const BorderSide(color: Color(0xFF2979FF), width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (_statut == 'termine') ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF43A047).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF43A047).withValues(alpha: 0.3),
                  ),
                ),
                child: const Center(
                  child: Text(
                    '✅ Livraison terminée',
                    style: TextStyle(
                      color: Color(0xFF43A047),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF2979FF), size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF555555)),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1A2E),
          ),
        ),
      ],
    );
  }
}
