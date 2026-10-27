import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

// ─── Modèle Reçu ─────────────────────────────────────────────────────────────
class ReceiptData {
  final String numeroCommande;
  /// Code de collecte (généré par le serveur) : présenté à la boutique
  /// par le livreur, ou par l'acheteur en cas de retrait en boutique.
  final String codePIN;
  /// Code de livraison (généré par le serveur) : l'acheteur le donne au
  /// livreur à la remise. Vide en cas de retrait en boutique.
  final String codeReception;
  final bool retraitEnBoutique;
  final DateTime heuresPaiement;
  final String acheteurNom;
  final String acheteurTel;
  final String boutique;
  final String livreurNom;
  final String adresseLivraison;
  final String modePaiement;
  final List<ReceiptItem> articles;
  final int sousTotal;
  final int remise;
  final int fraisLivraison;
  final int total;

  const ReceiptData({
    required this.numeroCommande,
    required this.codePIN,
    this.codeReception = '',
    this.retraitEnBoutique = false,
    required this.heuresPaiement,
    required this.acheteurNom,
    required this.acheteurTel,
    required this.boutique,
    required this.livreurNom,
    required this.adresseLivraison,
    required this.modePaiement,
    required this.articles,
    required this.sousTotal,
    required this.remise,
    required this.fraisLivraison,
    required this.total,
  });

  // ⚠️ Les codes et numéros sont désormais générés par le SERVEUR
  // (SupabaseService.codesCommande). Ces générateurs locaux ne doivent plus
  // être utilisés : un code fabriqué dans l'app n'est pas sûr.
  @Deprecated('Utiliser SupabaseService.codesCommande()')
  static String genererNumero() {
    final now = DateTime.now();
    final rand = Random().nextInt(9999).toString().padLeft(4, '0');
    return 'GD-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-$rand';
  }

  @Deprecated('Utiliser SupabaseService.codesCommande()')
  static String genererPIN() {
    return (10000 + Random().nextInt(90000)).toString();
  }

  @Deprecated('Utiliser SupabaseService.codesCommande()')
  static String genererCodeReception() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random();
    return List.generate(7, (index) => chars[rand.nextInt(chars.length)]).join();
  }
}

class ReceiptItem {
  final String nom;
  final String detail;
  final int prix;
  final int quantite;

  const ReceiptItem({
    required this.nom,
    required this.detail,
    required this.prix,
    required this.quantite,
  });
}

// ─── ÉCRAN REÇU ───────────────────────────────────────────────────────────────
class ReceiptScreen extends StatefulWidget {
  final ReceiptData data;

  const ReceiptScreen({super.key, required this.data});

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen>
    with TickerProviderStateMixin {
  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _dark = Color(0xFF1A1A2E);
  static const _grey = Color(0xFF6B7280);
  static const _green = Color(0xFF16A34A);
  static const _bg = Color(0xFFF4F7FB);

  bool _receptionVisible = false;
  bool _copiedReception = false;
  bool _pinVisible = false;
  bool _copiedPin = false;
  bool _isLoading = false;
  final ScreenshotController _screenshotController = ScreenshotController();
  late AnimationController _checkController;
  late Animation<double> _checkAnimation;

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _checkAnimation = CurvedAnimation(
      parent: _checkController,
      curve: Curves.elasticOut,
    );
    _checkController.forward();
  }

  @override
  void dispose() {
    _checkController.dispose();
    super.dispose();
  }

  String _fmt(num n) {
    final s = n.toInt().toString();
    final b = StringBuffer();
    final m = s.length % 3;
    for (int i = 0; i < s.length; i++) {
      if (i != 0 && (i - m) % 3 == 0) b.write('\u202F');
      b.write(s[i]);
    }
    return '${b.toString()} FCFA';
  }

  String _formatDate(DateTime dt) {
    final jours = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    final mois = [
      'Jan',
      'Fév',
      'Mar',
      'Avr',
      'Mai',
      'Jun',
      'Jul',
      'Aoû',
      'Sep',
      'Oct',
      'Nov',
      'Déc',
    ];
    return '${jours[dt.weekday - 1]} ${dt.day} ${mois[dt.month - 1]} ${dt.year} '
        'à ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  void _copierReception() {
    final code = widget.data.codeReception;
    if (code.isEmpty) return;
    Clipboard.setData(ClipboardData(text: code));
    setState(() => _copiedReception = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedReception = false);
    });
  }

  void _copierPin() {
    if (widget.data.codePIN.isEmpty) return;
    Clipboard.setData(ClipboardData(text: widget.data.codePIN));
    setState(() => _copiedPin = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedPin = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _dark),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Reçu de commande',
          style: TextStyle(
            color: _dark,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded, color: _blue),
            onPressed: _partager,
            tooltip: 'Partager',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        child: _buildReceiptContent(forCapture: false),
      ),
    );
  }

  Widget _buildReceiptContent({bool forCapture = false}) {
    final content = Column(
      children: [
            // ── Confirmation paiement ─────────────────────────────
            ScaleTransition(
              scale: _checkAnimation,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_green, Color(0xFF22C55E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: _green.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Commande confirmée !',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(widget.data.heuresPaiement),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        widget.data.numeroCommande,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Identification commande : N° + Code récupération + QR ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _cardDeco(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── En-tête de section ──
                  Row(
                    children: [
                      const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: _blue,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Identification commande',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: _dark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.data.retraitEnBoutique
                        ? 'Présentez ce QR Code et votre code de retrait à la boutique'
                        : 'Le QR Code identifie la commande. Vos codes restent privés.',
                    style: TextStyle(fontSize: 11, color: _grey),
                  ),
                  if (forCapture) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Les codes de sécurité ne figurent pas sur l\'image partagée.',
                      style: TextStyle(fontSize: 10, color: _grey, fontStyle: FontStyle.italic),
                    ),
                  ],
                  const SizedBox(height: 12),

                  // ── Numéro de commande ──
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: _blue.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _blue.withValues(alpha: 0.15)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.tag_rounded, color: _blue, size: 16),
                        const SizedBox(width: 8),
                        const Text(
                          'N° Commande',
                          style: TextStyle(fontSize: 11, color: _grey),
                        ),
                        const Spacer(),
                        Text(
                          widget.data.numeroCommande,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _blue,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── QR Code + Code récupération ──
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // QR Code
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              // qr_flutter : QR conforme à la norme, lisible par
                              // n'importe quel scanner. Ne contient que le n° de commande.
                              child: QrImageView(
                                data: widget.data.numeroCommande,
                                version: QrVersions.auto,
                                size: 120,
                                padding: EdgeInsets.zero,
                                backgroundColor: Colors.white,
                                eyeStyle: const QrEyeStyle(
                                  eyeShape: QrEyeShape.square,
                                  color: _dark,
                                ),
                                dataModuleStyle: const QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.square,
                                  color: _dark,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'N° de commande',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 10, color: _grey),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Codes de validation
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1. Code Récupération Vendeur (5 chiffres)
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6366F1).withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    widget.data.retraitEnBoutique ? 'Code de retrait' : 'Code de collecte',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFF4F46E5),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.data.codePIN.isEmpty
                                        ? '—'
                                        : (_pinVisible && !forCapture
                                            ? widget.data.codePIN
                                            : '•••••••'),
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF4F46E5),
                                      letterSpacing: _pinVisible ? 3 : 2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      GestureDetector(
                                        onTap: () => setState(
                                          () => _pinVisible = !_pinVisible,
                                        ),
                                        child: Icon(
                                          _pinVisible
                                              ? Icons.visibility_off_rounded
                                              : Icons.visibility_rounded,
                                          color: const Color(0xFF4F46E5),
                                          size: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      GestureDetector(
                                        onTap: _copierPin,
                                        child: Icon(
                                          _copiedPin
                                              ? Icons.check_rounded
                                              : Icons.copy_rounded,
                                          color: _copiedPin ? _green : const Color(0xFF4F46E5),
                                          size: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.data.retraitEnBoutique
                                        ? 'À présenter à la caisse de la boutique'
                                        : 'Le livreur le présente à la boutique',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 8.5, color: Color(0xFF6366F1), fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ),

                            if (!widget.data.retraitEnBoutique) ...[
                            const SizedBox(height: 10),

                            // 2. Code de livraison (7 chiffres, généré par le serveur)
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFF10B981).withValues(alpha: 0.3),
                                ),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'Code de livraison',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFF047857),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.data.codeReception.isEmpty
                                        ? '—'
                                        : (_receptionVisible && !forCapture
                                            ? widget.data.codeReception
                                            : '•••••••'),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF047857),
                                      letterSpacing: _receptionVisible ? 2 : 1.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      GestureDetector(
                                        onTap: () => setState(
                                          () => _receptionVisible = !_receptionVisible,
                                        ),
                                        child: Icon(
                                          _receptionVisible
                                              ? Icons.visibility_off_rounded
                                              : Icons.visibility_rounded,
                                          color: const Color(0xFF047857),
                                          size: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      GestureDetector(
                                        onTap: _copierReception,
                                        child: Icon(
                                          _copiedReception
                                              ? Icons.check_rounded
                                              : Icons.copy_rounded,
                                          color: _copiedReception ? _green : const Color(0xFF047857),
                                          size: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'À donner au livreur, uniquement à la remise',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 8.5, color: Color(0xFF047857), fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ),
                            ],
                            if (widget.data.codePIN.isEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Codes en cours de préparation : retrouvez-les dans « Suivi des achats ».',
                                style: TextStyle(fontSize: 9.5, color: _grey),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Détails commande ──────────────────────────────────
            _sectionCard(
              icon: Icons.receipt_long_outlined,
              titre: 'Détails de la commande',
              child: Column(
                children: [
                  ...widget.data.articles.map(
                    (a) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _bg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.inventory_2_outlined,
                              color: _blue,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.nom,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: _dark,
                                  ),
                                ),
                                Text(
                                  a.detail,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: _grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _fmt(a.prix),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: _blue,
                                ),
                              ),
                              Text(
                                'x${a.quantite}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _grey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(),
                  _montantRow('Sous-total', _fmt(widget.data.sousTotal)),
                  _montantRow(
                    'Remise',
                    '- ${_fmt(widget.data.remise)}',
                    color: _green,
                  ),
                  _montantRow(
                    'Frais livraison',
                    _fmt(widget.data.fraisLivraison),
                  ),
                  const Divider(),
                  _montantRow(
                    'Total payé',
                    _fmt(widget.data.total),
                    isTotal: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Infos livraison ───────────────────────────────────
            _sectionCard(
              icon: Icons.local_shipping_outlined,
              titre: 'Informations de livraison',
              child: Column(
                children: [
                  _infoLigne(
                    Icons.person_rounded,
                    'Acheteur',
                    widget.data.acheteurNom,
                  ),
                  _infoLigne(
                    Icons.phone_rounded,
                    'Téléphone',
                    widget.data.acheteurTel,
                  ),
                  _infoLigne(
                    Icons.storefront_rounded,
                    'Boutique',
                    widget.data.boutique,
                  ),
                  _infoLigne(
                    Icons.delivery_dining_rounded,
                    'Livreur',
                    widget.data.livreurNom,
                  ),
                  _infoLigne(
                    Icons.location_on_rounded,
                    'Livraison',
                    widget.data.adresseLivraison,
                  ),
                  _infoLigne(
                    Icons.payment_rounded,
                    'Paiement',
                    widget.data.modePaiement,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Comment ça marche ─────────────────────────────────
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _blue.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _blue.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: _blue,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.data.retraitEnBoutique
                            ? 'Comment récupérer votre commande ?'
                            : 'Comment se passe la livraison ?',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _dark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (widget.data.retraitEnBoutique) ...[
                    _etape('1', 'Rendez-vous à la boutique ${widget.data.boutique}'),
                    _etape('2', 'Présentez votre code de retrait (et le QR Code) à la caisse'),
                    _etape('3', 'La boutique vérifie et vous remet votre commande'),
                  ] else ...[
                    _etape('1', 'Le livreur se rend à la boutique ${widget.data.boutique}'),
                    _etape('2', 'Il présente le code de collecte à la boutique'),
                    _etape('3', 'La boutique vérifie et lui remet le colis'),
                    _etape('4', 'Le livreur se rend à : ${widget.data.adresseLivraison}'),
                    _etape('5', 'Vous lui donnez votre code de livraison à 7 chiffres, uniquement à la remise du colis'),
                  ],
                ],
              ),
            ),


            if (!forCapture) ...[
              const SizedBox(height: 16),

              // ── Boutons action ────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _isLoading ? null : _capturer,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _blue),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Center(
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: _blue,
                                  ),
                                )
                              : const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.screenshot_monitor_rounded, color: _blue, size: 18),
                                    SizedBox(width: 6),
                                    Text(
                                      'Capturer',
                                      style: TextStyle(color: _blue, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: _isLoading ? null : _imprimer,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_blue, _teal]),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: _blue.withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.print_rounded, color: Colors.white, size: 18),
                                    SizedBox(width: 6),
                                    Text(
                                      'Imprimer',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Bouton retour accueil ─────────────────────────────
              GestureDetector(
                onTap: () => Navigator.of(context).popUntil(
                  (route) => route.isFirst,
                ),
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_blue, _teal]),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.home_rounded, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Retour à l\'accueil',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
            ],
            Text(
              'GoDeliver — Reçu généré le '
              '${_formatDate(widget.data.heuresPaiement)}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: _grey),
            ),
            const SizedBox(height: 8),
            Text(
              'Ce reçu récapitule votre commande et son mode de paiement.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: _grey),
            ),
            const SizedBox(height: 20),
      ],
    );

    if (forCapture) {
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Material(
          color: _bg,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: content,
          ),
        ),
      );
    }
    return content;
  }

  Future<void> _partager() async {
    setState(() => _isLoading = true);
    try {
      final pdfBytes = await _genererPDF();
      await Share.shareXFiles(
        [
          XFile.fromData(
            pdfBytes,
            mimeType: 'application/pdf',
            name: 'recu_${widget.data.numeroCommande}.pdf',
          )
        ],
        subject: 'Reçu GoDeliver — ${widget.data.numeroCommande}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _capturer() async {
    setState(() => _isLoading = true);
    try {
      final Uint8List imageBytes = await _screenshotController.captureFromWidget(
        _buildReceiptContent(forCapture: true),
        context: context,
        pixelRatio: 2.0,
        delay: Duration.zero,
      );
      
      await Share.shareXFiles(
        [
          XFile.fromData(
            imageBytes,
            mimeType: 'image/png',
            name: 'recu_${widget.data.numeroCommande}.png',
          )
        ],
        subject: 'Reçu GoDeliver — ${widget.data.numeroCommande}',
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image du reçu prête !'),
            backgroundColor: _green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _imprimer() async {
    setState(() => _isLoading = true);
    try {
      final pdfBytes = await _genererPDF();
      await Printing.layoutPdf(
        onLayout: (_) async => pdfBytes,
        name: 'Reçu_GoDeliver_${widget.data.numeroCommande}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Format monétaire compatible avec la police standard du PDF
  /// (l'espace insécable fine de _fmt n'y existe pas).
  String _fmtPdf(num n) {
    final str = n.toInt().toString();
    final b = StringBuffer();
    final m = str.length % 3;
    for (int i = 0; i < str.length; i++) {
      if (i != 0 && (i - m) % 3 == 0) b.write(' ');
      b.write(str[i]);
    }
    return '${b.toString()} FCFA';
  }

  Future<Uint8List> _genererPDF() async {
    final pdf = pw.Document();
    final d = widget.data;
    const bleu = PdfColor.fromInt(0xFF2196F3);
    const gris = PdfColor.fromInt(0xFF6B7280);

    pw.Widget ligne(String label, String valeur, {bool gras = false}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(label, style: pw.TextStyle(color: gras ? PdfColors.black : gris,
                  fontWeight: gras ? pw.FontWeight.bold : pw.FontWeight.normal)),
              pw.Text(valeur, style: pw.TextStyle(
                  fontWeight: gras ? pw.FontWeight.bold : pw.FontWeight.normal,
                  color: gras ? bleu : PdfColors.black)),
            ],
          ),
        );

    pw.Widget cellule(String t, {bool entete = false, pw.TextAlign align = pw.TextAlign.left}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.all(5),
          child: pw.Text(t, textAlign: align,
              style: pw.TextStyle(fontWeight: entete ? pw.FontWeight.bold : pw.FontWeight.normal)),
        );

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('GoDeliver', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: bleu)),
            pw.Text('Reçu de commande', style: const pw.TextStyle(fontSize: 14, color: gris)),
            pw.SizedBox(height: 16),
            ligne('N° de commande', d.numeroCommande, gras: true),
            ligne('Date', _formatDate(d.heuresPaiement)),
            ligne('Mode de réception', d.retraitEnBoutique ? 'Retrait en boutique' : 'Livraison'),
            ligne('Mode de paiement', d.modePaiement),
            pw.Divider(),
            ligne('Acheteur', d.acheteurNom),
            ligne('Téléphone', d.acheteurTel),
            ligne('Boutique', d.boutique),
            if (!d.retraitEnBoutique) ligne('Livreur', d.livreurNom),
            ligne(d.retraitEnBoutique ? 'Adresse de la boutique' : 'Adresse de livraison', d.adresseLivraison),
            pw.SizedBox(height: 16),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              columnWidths: const {
                0: pw.FlexColumnWidth(4),
                1: pw.FlexColumnWidth(1),
                2: pw.FlexColumnWidth(2),
                3: pw.FlexColumnWidth(2),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    cellule('Article', entete: true),
                    cellule('Qté', entete: true, align: pw.TextAlign.center),
                    cellule('Prix', entete: true, align: pw.TextAlign.right),
                    cellule('Total', entete: true, align: pw.TextAlign.right),
                  ],
                ),
                ...d.articles.map((a) => pw.TableRow(children: [
                      cellule(a.detail.isNotEmpty ? '${a.nom}\n${a.detail}' : a.nom),
                      cellule('${a.quantite}', align: pw.TextAlign.center),
                      cellule(_fmtPdf(a.prix), align: pw.TextAlign.right),
                      cellule(_fmtPdf(a.prix * a.quantite), align: pw.TextAlign.right),
                    ])),
              ],
            ),
            pw.SizedBox(height: 12),
            ligne('Sous-total', _fmtPdf(d.sousTotal)),
            if (d.remise > 0) ligne('Remise', '- ${_fmtPdf(d.remise)}'),
            ligne('Frais de livraison', d.retraitEnBoutique ? '0 FCFA' : _fmtPdf(d.fraisLivraison)),
            pw.Divider(),
            ligne('Total', _fmtPdf(d.total), gras: true),
            pw.Spacer(),
            pw.Text(
              'Pour votre sécurité, les codes de collecte et de livraison ne figurent pas '
              'sur ce document. Consultez-les dans l\'application GoDeliver.',
              style: const pw.TextStyle(fontSize: 9, color: gris),
            ),
          ],
        ),
      ),
    );

    return pdf.save();
  }

  BoxDecoration _cardDeco() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.04),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ],
  );

  Widget _sectionCard({
    required IconData icon,
    required String titre,
    required Widget child,
  }) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _cardDeco(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: _blue, size: 18),
            const SizedBox(width: 8),
            Text(
              titre,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: _dark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );

  Widget _infoLigne(IconData icon, String label, String valeur) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: _blue, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 10, color: _grey)),
              Text(
                valeur,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _dark,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _montantRow(
    String label,
    String val, {
    Color? color,
    bool isTotal = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 15 : 13,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            color: isTotal ? _dark : _grey,
          ),
        ),
        Text(
          val,
          style: TextStyle(
            fontSize: isTotal ? 17 : 13,
            fontWeight: FontWeight.bold,
            color: color ?? (isTotal ? _blue : _dark),
          ),
        ),
      ],
    ),
  );

  Widget _etape(String num, String texte) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(color: _blue, shape: BoxShape.circle),
          child: Center(
            child: Text(
              num,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texte,
            style: const TextStyle(fontSize: 12, color: _dark),
          ),
        ),
      ],
    ),
  );
}
