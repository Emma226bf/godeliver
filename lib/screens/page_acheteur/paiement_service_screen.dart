import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/demande_service.dart';
import '../../services/supabase_service.dart';

/// Écran de paiement après acceptation de l'acteur.
/// Étapes : choix moyen → saisie numéro → OTP simulé → confirmation
class PaiementServiceScreen extends StatefulWidget {
  final DemandeService demande;
  final String nomActeur;
  final double noteActeur;
  final Color couleurType;
  /// ID de la ligne `livraisons` dans Supabase
  final String livraisonId;
  /// Montant enregistré en base (colonne `montant`). Prioritaire sur le calcul local.
  final int? montant;

  const PaiementServiceScreen({
    super.key,
    required this.demande,
    required this.nomActeur,
    required this.noteActeur,
    required this.couleurType,
    required this.livraisonId,
    this.montant,
  });

  @override
  State<PaiementServiceScreen> createState() => _PaiementServiceScreenState();
}

class _PaiementServiceScreenState extends State<PaiementServiceScreen> {
  // ── Étapes paiement ──────────────────────────────────────────
  // 0 = choix moyen, 1 = saisie numéro, 2 = OTP, 3 = confirmé
  int _etape = 0;

  // ── Données ──────────────────────────────────────────────────
  String? _moyenChoisi;
  String? _moyenLabel;
  final _numeroCtrl = TextEditingController();
  final _otpCtrl    = TextEditingController();
  bool _isLoading   = false;
  String _otpSimule = '123456'; // En prod : reçu par SMS depuis l'opérateur

  // ── Moyens de paiement ────────────────────────────────────────
  static const List<Map<String, dynamic>> _moyens = [
    {'code': 'orange_money',  'label': 'Orange Money',  'emoji': '🟠', 'color': Color(0xFFFF6B00), 'prefix': '+226 7'},
    {'code': 'moov_money',    'label': 'Moov Money',    'emoji': '🔵', 'color': Color(0xFF0066CC), 'prefix': '+226 6'},
    {'code': 'telecel_money', 'label': 'Télécel Money', 'emoji': '🟣', 'color': Color(0xFF8B5CF6), 'prefix': '+226 5'},
    {'code': 'wave',          'label': 'Wave',           'emoji': '🌊', 'color': Color(0xFF0EA5E9), 'prefix': '+226'},
    {'code': 'sank_money',    'label': 'Sank Money',    'emoji': '🟢', 'color': Color(0xFF16A34A), 'prefix': '+226'},
    {'code': 'coris_money',   'label': 'Coris Money',   'emoji': '🔴', 'color': Color(0xFFDC2626), 'prefix': '+226'},
    {'code': 'carte_bancaire','label': 'Carte bancaire','emoji': '💳', 'color': Color(0xFF1A56DB), 'prefix': ''},
  ];

  // ── Prix ─────────────────────────────────────────────────────
  // Même formule que nouvelle_demande_screen : (distance × 200) + 300, 500 si distance inconnue.
  // Le montant enregistré en base reste la référence quand il est disponible.
  int get _prixBase => widget.demande.distanceKm != null
      ? (widget.demande.distanceKm! * 200).round() + 300
      : 500;
  int get _total => widget.montant ?? (_prixBase + widget.demande.montantAssurance);

  Timer? _otpTimer;
  int _secondesOTP = 120;
  bool _otpExpire  = false;

  @override
  void dispose() {
    _numeroCtrl.dispose();
    _otpCtrl.dispose();
    _otpTimer?.cancel();
    super.dispose();
  }

  void _demarrerTimerOTP() {
    _otpTimer?.cancel();
    setState(() { _secondesOTP = 120; _otpExpire = false; });
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _secondesOTP--;
        if (_secondesOTP <= 0) { t.cancel(); _otpExpire = true; }
      });
    });
  }

  Future<void> _validerNumero() async {
    if (_numeroCtrl.text.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Numéro invalide')));
      return;
    }
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 2)); // Simulation envoi OTP
    if (!mounted) return;
    setState(() { _isLoading = false; _etape = 2; });
    _demarrerTimerOTP();
  }

  // Codes générés après le paiement (numero_commande, code_collecte, code_livraison)
  Map<String, String>? _codes;

  /// Enregistre le paiement côté serveur (fonction confirmer_paiement_demande),
  /// qui vérifie le délai de 10 min et génère les codes de sécurité.
  Future<bool> _enregistrerPaiement() async {
    try {
      final codes = await SupabaseService.confirmerPaiementDemande(
          widget.livraisonId, moyenPaiement: _moyenChoisi ?? 'inconnu');
      _codes = codes;
      return true;
    } catch (e) {
      if (mounted) {
        final msg = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Paiement non enregistré : $msg'), backgroundColor: Colors.red));
      }
      return false;
    }
  }

  Future<void> _validerOTP() async {
    if (_otpCtrl.text != _otpSimule) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Code OTP incorrect'), backgroundColor: Colors.red));
      return;
    }
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 2)); // Simulation traitement
    final ok = await _enregistrerPaiement();
    if (!mounted) return;
    setState(() { _isLoading = false; if (ok) _etape = 3; });
  }

  Future<void> _validerCarteInfo() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 2));
    final ok = await _enregistrerPaiement();
    if (!mounted) return;
    setState(() { _isLoading = false; if (ok) _etape = 3; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        backgroundColor: widget.couleurType,
        elevation: 0,
        automaticallyImplyLeading: _etape < 3,
        leading: _etape < 3 && _etape > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                onPressed: () => setState(() => _etape--))
            : null,
        title: Text(
          _etape == 3 ? 'Paiement confirmé !' : 'Paiement sécurisé',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _buildBody(),
    );
  }


  Widget _buildBody() {
    switch (_etape) {
      case 0: return _buildChoixMoyen();
      case 1: return _buildSaisieNumero();
      case 2: return _buildOTP();
      case 3: return _buildConfirme();
      default: return const SizedBox();
    }
  }

  // ── Étape 0 : Choix moyen ─────────────────────────────────────
  Widget _buildChoixMoyen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Résumé montant
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              gradient: LinearGradient(colors: [widget.couleurType, widget.couleurType.withOpacity(0.7)]),
              borderRadius: BorderRadius.circular(16)),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Montant à payer', style: TextStyle(color: Colors.white70, fontSize: 12)),
              Text('$_total FCFA',
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
              Text('Acteur : ${widget.nomActeur}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Icon(Icons.lock_rounded, color: Colors.white, size: 28),
              const Text('Sécurisé', style: TextStyle(color: Colors.white70, fontSize: 11)),
            ]),
          ]),
        ),
        const SizedBox(height: 8),
        _infoBox(Icons.security_rounded, widget.couleurType,
            'Votre argent est bloque et libere a l acteur uniquement apres confirmation de la livraison.'),
        const SizedBox(height: 20),

        const Text('Choisissez votre moyen de paiement',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A))),
        const SizedBox(height: 14),

        ..._moyens.map((m) {
          final selected = _moyenChoisi == m['code'];
          return GestureDetector(
            onTap: () => setState(() {
              _moyenChoisi = m['code'] as String;
              _moyenLabel  = m['label'] as String;
            }),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: selected ? (m['color'] as Color).withOpacity(0.08) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: selected ? m['color'] as Color : Colors.grey.shade200,
                    width: selected ? 2 : 1)),
              child: Row(children: [
                Text(m['emoji'] as String, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 14),
                Expanded(child: Text(m['label'] as String,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                        color: selected ? m['color'] as Color : const Color(0xFF0F172A)))),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: m['color'] as Color)
                else
                  Icon(Icons.radio_button_unchecked, color: Colors.grey.shade400),
              ]),
            ),
          );
        }).toList(),

        const SizedBox(height: 20),
        SizedBox(width: double.infinity,
          child: ElevatedButton(
            onPressed: _moyenChoisi == null ? null : () => setState(() => _etape = 1),
            style: ElevatedButton.styleFrom(
                backgroundColor: widget.couleurType,
                disabledBackgroundColor: Colors.grey.shade300,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14), elevation: 0),
            child: const Text('Continuer',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)))),
      ]),
    );
  }

  // ── Étape 1 : Saisie numéro / infos carte ─────────────────────
  Widget _buildSaisieNumero() {
    final estCarte = _moyenChoisi == 'carte_bancaire';
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // En-tête moyen choisi
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200)),
          child: Row(children: [
            Text(_moyens.firstWhere((m) => m['code'] == _moyenChoisi)['emoji'] as String,
                style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 10),
            Text(_moyenLabel ?? '',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const Spacer(),
            Text('$_total FCFA',
                style: TextStyle(fontWeight: FontWeight.bold, color: widget.couleurType, fontSize: 15)),
          ]),
        ),
        const SizedBox(height: 24),

        if (!estCarte) ...[
          const Text('Numéro de compte',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A))),
          const SizedBox(height: 10),
          TextField(
            controller: _numeroCtrl,
            keyboardType: TextInputType.phone,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.phone_rounded),
              hintText: '+226 XX XX XX XX',
              filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300))),
          ),
          const SizedBox(height: 12),
          _infoBox(Icons.sms_rounded, widget.couleurType,
              'Un code OTP sera envoye sur ce numero pour confirmer le paiement.'),
        ] else ...[
          // Infos carte bancaire
          const Text('Informations de carte',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A))),
          const SizedBox(height: 10),
          _champCarte('Numéro de carte', '0000 0000 0000 0000', TextInputType.number),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _champCarte('Date d\'expiration', 'MM/AA', TextInputType.datetime)),
            const SizedBox(width: 10),
            Expanded(child: _champCarte('CVV', '•••', TextInputType.number)),
          ]),
          const SizedBox(height: 10),
          _champCarte('Nom sur la carte', 'PRÉNOM NOM', TextInputType.name),
        ],

        const SizedBox(height: 24),
        SizedBox(width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading ? null
                : estCarte ? _validerCarteInfo
                : _validerNumero,
            style: ElevatedButton.styleFrom(
                backgroundColor: widget.couleurType,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14), elevation: 0),
            child: _isLoading
                ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(estCarte ? 'Payer $_total FCFA' : 'Recevoir le code OTP',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)))),
      ]),
    );
  }

  Widget _champCarte(String label, String hint, TextInputType type) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
      const SizedBox(height: 4),
      TextField(keyboardType: type,
        decoration: InputDecoration(hintText: hint,
          filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey.shade300)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey.shade300)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12))),
    ]);
  }

  // ── Étape 2 : OTP ─────────────────────────────────────────────
  Widget _buildOTP() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: widget.couleurType.withOpacity(0.08),
              shape: BoxShape.circle),
          child: Icon(Icons.sms_rounded, color: widget.couleurType, size: 48)),
        const SizedBox(height: 24),
        const Text('Code OTP envoyé',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 8),
        Text('Entrez le code reçu sur le ${_numeroCtrl.text}',
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            textAlign: TextAlign.center),
        const SizedBox(height: 8),
        // En mode démo : afficher le code simulé
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: Colors.amber.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8)),
          child: Text('[ Démo : code = $_otpSimule ]',
              style: const TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.w600))),
        const SizedBox(height: 24),

        // Champ OTP
        TextField(
          controller: _otpCtrl,
          keyboardType: TextInputType.number,
          maxLength: 6,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 8),
          decoration: InputDecoration(
            counterText: '',
            filled: true, fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: widget.couleurType)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: widget.couleurType, width: 2)),
            hintText: '000000',
            hintStyle: const TextStyle(color: Colors.grey, letterSpacing: 8)),
        ),
        const SizedBox(height: 12),

        // Timer
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.timer_rounded, size: 14,
              color: _otpExpire ? Colors.red : const Color(0xFF64748B)),
          const SizedBox(width: 4),
          Text(_otpExpire ? 'Code expiré'
              : 'Expire dans ${_secondesOTP ~/ 60}:${(_secondesOTP % 60).toString().padLeft(2, '0')}',
              style: TextStyle(fontSize: 12,
                  color: _otpExpire ? Colors.red : const Color(0xFF64748B))),
        ]),
        if (_otpExpire)
          TextButton(
            onPressed: () { setState(() { _etape = 1; }); },
            child: const Text('Renvoyer le code')),

        const SizedBox(height: 24),
        SizedBox(width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading || _otpExpire ? null : _validerOTP,
            style: ElevatedButton.styleFrom(
                backgroundColor: widget.couleurType,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14), elevation: 0),
            child: _isLoading
                ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Confirmer le paiement',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)))),
      ]),
    );
  }

  // ── Étape 3 : Confirmation ────────────────────────────────────
  Widget _buildConfirme() {
    final codeClient   = _codes?['code_livraison'];
    final codeCollecte = _codes?['code_collecte'];
    final numero       = _codes?['numero_commande'];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const SizedBox(height: 20),
        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(shape: BoxShape.circle,
              color: const Color(0xFF16A34A).withOpacity(0.1)),
          child: const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 64)),
        const SizedBox(height: 20),
        const Text('Paiement confirmé !',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF16A34A))),
        const SizedBox(height: 8),
        Text('${widget.nomActeur} est en route',
            style: const TextStyle(fontSize: 14, color: Color(0xFF64748B))),
        const SizedBox(height: 24),

        // Code de livraison client (le vrai code_confirmation stocké en base)
        if (codeClient != null) Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              gradient: LinearGradient(colors: [widget.couleurType, widget.couleurType.withOpacity(0.7)]),
              borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            const Text('Votre code de livraison',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 8),
            Text(codeClient,
                style: const TextStyle(color: Colors.white, fontSize: 36,
                    fontWeight: FontWeight.bold, letterSpacing: 8)),
            const SizedBox(height: 8),
            const Text('Donnez ce code au livreur à la réception pour confirmer la livraison.',
                style: TextStyle(color: Colors.white70, fontSize: 11),
                textAlign: TextAlign.center),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: codeClient));
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Code copié !')));
              },
              icon: const Icon(Icons.copy_rounded, color: Colors.white, size: 16),
              label: const Text('Copier', style: TextStyle(color: Colors.white))),
          ]),
        ),
        const SizedBox(height: 16),

        if (codeCollecte != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.3), width: 1.5)),
            child: Column(children: [
              const Text('Code de collecte',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              const SizedBox(height: 6),
              Text(codeCollecte, style: const TextStyle(color: Color(0xFF7C3AED), fontSize: 26,
                  fontWeight: FontWeight.bold, letterSpacing: 6)),
              const SizedBox(height: 6),
              const Text('À envoyer à la personne qui détient le colis : elle le dictera au livreur.',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 11), textAlign: TextAlign.center),
            ]),
          ),
          const SizedBox(height: 16),
        ],

        // Infos récap
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade200)),
          child: Column(children: [
            if (numero != null) ...[
              _recapLigne('N° de commande', numero, Icons.confirmation_number_rounded),
              _divider(),
            ],
            _recapLigne('Acteur', widget.nomActeur, Icons.person_rounded),
            _divider(),
            _recapLigne('Moyen de paiement', _moyenLabel ?? '', Icons.payment_rounded),
            _divider(),
            _recapLigne('Montant débité', '$_total FCFA', Icons.monetization_on_rounded,
                valueColor: widget.couleurType),
          ]),
        ),
        const SizedBox(height: 24),

        SizedBox(width: double.infinity,
          child: ElevatedButton.icon(
            // Retour au suivi : les codes y restent consultables
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.track_changes_rounded, color: Colors.white),
            label: const Text('Suivre ma demande',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
                backgroundColor: widget.couleurType,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14), elevation: 0))),
      ]),
    );
  }

  Widget _recapLigne(String label, String value, IconData icon, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Icon(icon, size: 16, color: widget.couleurType),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13))),
        Text(value, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
            color: valueColor ?? const Color(0xFF0F172A))),
      ]));
  }

  Widget _divider() => Divider(height: 1, color: Colors.grey.shade100);

  Widget _infoBox(IconData icon, Color color, String texte) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.15))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 16), const SizedBox(width: 8),
        Expanded(child: Text(texte, style: TextStyle(color: color, fontSize: 12, height: 1.4))),
      ]));
  }
}