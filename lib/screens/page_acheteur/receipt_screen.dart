import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

// ─── Modèle Reçu ─────────────────────────────────────────────────────────────
class ReceiptData {
  final String numeroCommande;
  final String codePIN;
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

  // Générer un numéro de commande unique
  static String genererNumero() {
    final now = DateTime.now();
    final rand = Random().nextInt(9999).toString().padLeft(4, '0');
    return 'GD-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-$rand';
  }

  // Générer un code PIN à 6 chiffres
  static String genererPIN() {
    return (100000 + Random().nextInt(900000)).toString();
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

  bool _pinVisible = false;
  bool _copied = false;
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

  void _copierPIN() {
    Clipboard.setData(ClipboardData(text: widget.data.codePIN));
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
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
          'Reçu de paiement',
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
                      'Paiement confirmé !',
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

            // ── QR Code + PIN ──────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _cardDeco(),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: _blue,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Identification Livreur / Boutique',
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
                    'Présentez ce QR Code + PIN à la boutique',
                    style: TextStyle(fontSize: 11, color: _grey),
                  ),
                  const SizedBox(height: 16),

                  Row(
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
                              child: CustomPaint(
                                size: const Size(130, 130),
                                painter: _QRPainter(
                                  data:
                                      '${widget.data.numeroCommande}|'
                                      '${widget.data.codePIN}|'
                                      '${widget.data.acheteurNom}|'
                                      '${widget.data.livreurNom}',
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Scanner à la boutique',
                              style: TextStyle(fontSize: 10, color: _grey),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),

                      // PIN
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _blue.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _blue.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'Code PIN',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _grey,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _pinVisible
                                        ? widget.data.codePIN
                                        : '••••••',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: _blue,
                                      letterSpacing: _pinVisible ? 4 : 2,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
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
                                          color: _blue,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      GestureDetector(
                                        onTap: _copierPIN,
                                        child: Icon(
                                          _copied
                                              ? Icons.check_rounded
                                              : Icons.copy_rounded,
                                          color: _copied ? _green : _blue,
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                '⚠️ Ne partagez pas\nce code',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.orange,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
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
                      const Text(
                        'Comment récupérer votre commande ?',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _dark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _etape(
                    '1',
                    'Le livreur se rend à la boutique '
                        '${widget.data.boutique}',
                  ),
                  _etape(
                    '2',
                    'Il présente le QR Code ou le code PIN '
                        '${_pinVisible ? widget.data.codePIN : "••••••"} à la boutique',
                  ),
                  _etape(
                    '3',
                    'La boutique vérifie et remet le colis au livreur',
                  ),
                  _etape(
                    '4',
                    'Le livreur livre à : '
                        '${widget.data.adresseLivraison}',
                  ),
                  _etape(
                    '5',
                    'Vous recevez votre commande et confirmez '
                        'la réception',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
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
                      'Paiement confirmé !',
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

            // ── QR Code + PIN ──────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _cardDeco(),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: _blue,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Identification Livreur / Boutique',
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
                    'Présentez ce QR Code + PIN à la boutique',
                    style: TextStyle(fontSize: 11, color: _grey),
                  ),
                  const SizedBox(height: 16),

                  Row(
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
                              child: CustomPaint(
                                size: const Size(130, 130),
                                painter: _QRPainter(
                                  data:
                                      '${widget.data.numeroCommande}|'
                                      '${widget.data.codePIN}|'
                                      '${widget.data.acheteurNom}|'
                                      '${widget.data.livreurNom}',
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Scanner à la boutique',
                              style: TextStyle(fontSize: 10, color: _grey),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),

                      // PIN
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _blue.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _blue.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'Code PIN',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _grey,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _pinVisible
                                        ? widget.data.codePIN
                                        : '••••••',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: _blue,
                                      letterSpacing: _pinVisible ? 4 : 2,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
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
                                          color: _blue,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      GestureDetector(
                                        onTap: _copierPIN,
                                        child: Icon(
                                          _copied
                                              ? Icons.check_rounded
                                              : Icons.copy_rounded,
                                          color: _copied ? _green : _blue,
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                '⚠️ Ne partagez pas\nce code',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.orange,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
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
                      const Text(
                        'Comment récupérer votre commande ?',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _dark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _etape(
                    '1',
                    'Le livreur se rend à la boutique '
                        '${widget.data.boutique}',
                  ),
                  _etape(
                    '2',
                    'Il présente le QR Code ou le code PIN '
                        '${_pinVisible ? widget.data.codePIN : "••••••"} à la boutique',
                  ),
                  _etape(
                    '3',
                    'La boutique vérifie et remet le colis au livreur',
                  ),
                  _etape(
                    '4',
                    'Le livreur livre à : '
                        '${widget.data.adresseLivraison}',
                  ),
                  _etape(
                    '5',
                    'Vous recevez votre commande et confirmez '
                        'la réception',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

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
              'Ce reçu est valable comme preuve de paiement.',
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

  Future<Uint8List> _genererPDF() async {
    final pdf = pw.Document();
    final d = widget.data;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Text('Reçu de paiement ${d.numeroCommande}'),
          );
        },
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

// ─── QR Code Painter (simplifié) ─────────────────────────────────────────────
class _QRPainter extends CustomPainter {
  final String data;
  const _QRPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF1A1A2E);
    final paintW = Paint()..color = Colors.white;
    final cell = size.width / 21;

    // Fond blanc
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.white,
    );

    // Générer une matrice pseudo-aléatoire basée sur les données
    final hash = data.codeUnits.fold(0, (a, b) => a ^ b * 31);
    final rand = Random(hash);

    for (int row = 0; row < 21; row++) {
      for (int col = 0; col < 21; col++) {
        // Coins de détection (7x7)
        if (_isFinderPattern(row, col)) {
          _drawFinderCell(canvas, paint, paintW, row, col, cell);
          continue;
        }
        // Zone silencieuse autour des coins
        if (_isSilentZone(row, col)) continue;

        // Données
        if (rand.nextBool()) {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, row * cell, cell, cell),
            paint,
          );
        }
      }
    }
  }

  bool _isFinderPattern(int r, int c) =>
      (r < 7 && c < 7) || (r < 7 && c > 13) || (r > 13 && c < 7);

  bool _isSilentZone(int r, int c) =>
      (r == 7 && c <= 7) ||
      (r <= 7 && c == 7) ||
      (r == 7 && c >= 14) ||
      (r <= 7 && c == 13) ||
      (r == 14 && c <= 7) ||
      (r >= 14 && c == 7);

  void _drawFinderCell(
    Canvas canvas,
    Paint dark,
    Paint light,
    int r,
    int c,
    double cell,
  ) {
    // Simplifié : dessiner juste les cellules noires du coin
    final localR = r < 7 ? r : (r > 13 ? r - 14 : r);
    final localC = c < 7 ? c : (c > 13 ? c - 14 : c);

    bool isDark =
        (localR == 0 || localR == 6 || localC == 0 || localC == 6) ||
        (localR >= 2 && localR <= 4 && localC >= 2 && localC <= 4);

    canvas.drawRect(
      Rect.fromLTWH(c * cell, r * cell, cell, cell),
      isDark ? dark : light,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
