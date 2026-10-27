import 'dart:async';
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/demande_service.dart';
import '../../services/supabase_service.dart';
import 'paiement_service_screen.dart';

const _dark   = Color(0xFF0F172A);
const _grey   = Color(0xFF64748B);
const _bg     = Color(0xFFF0F4FF);
const _white  = Color(0xFFFFFFFF);
const _green  = Color(0xFF16A34A);
const _orange = Color(0xFFF59E0B);
const _purple = Color(0xFF7C3AED);
const _red    = Color(0xFFDC2626);

/// Suivi d'une demande de service côté acheteur.
///
/// Flow :
///  1. en_attente                         → on attend que l'acteur accepte
///  2. acteur accepte (statut en_cours)   → 10 min pour payer (sinon annulation)
///  3. paiement_statut = 'paye'           → codes générés et affichés, l'acteur part
///  4. code_collecte_verifie = true       → colis récupéré, en route
///  5. statut termine / livre             → livraison terminée
class SuiviDemandeScreen extends StatefulWidget {
  final DemandeService demande;
  final String nomActeur;
  final double noteActeur;
  final String livraisonId;
  // Conservés pour compatibilité avec d'autres appels : les codes sont
  // désormais lus depuis Supabase, une fois la demande payée.
  final String? numeroCommande;
  final String? codeCollecte;
  final String? codeLivraison;

  const SuiviDemandeScreen({
    super.key,
    required this.demande,
    required this.nomActeur,
    required this.noteActeur,
    required this.livraisonId,
    this.numeroCommande,
    this.codeCollecte,
    this.codeLivraison,
  });

  @override
  State<SuiviDemandeScreen> createState() => _SuiviDemandeScreenState();
}

class _SuiviDemandeScreenState extends State<SuiviDemandeScreen> {
  StreamSubscription? _sub;
  Map<String, dynamic>? _livraison;
  bool _chargement = true;

  // ── Timer de paiement ─────────────────────────────────────────
  Timer? _timerPaiement;
  DateTime? _deadlinePaiement;
  int _secondesRestantes = 600; // 10 min par défaut
  bool _annulationEnCours = false;

  bool _commandeCopiee = false;
  bool _collecteVisible = false;
  bool _collecteCopie   = false;
  bool _codeVisible = false;
  bool _codeCopie   = false;

  IconData get _iconeType {
    switch (widget.demande.typeService) {
      case TypeService.livraisonColis: return Icons.shopping_bag_rounded;
      case TypeService.envoiColis:     return Icons.send_rounded;
      case TypeService.chauffeur:      return Icons.drive_eta_rounded;
      case TypeService.coursierPied:   return Icons.directions_bus_rounded;
    }
  }

  @override
  void initState() {
    super.initState();
    _abonnerStream();
  }

  void _abonnerStream() {
    _sub = SupabaseService.getOrdersStream().listen((livraisons) {
      final match = livraisons.firstWhere(
        (l) => l['id'].toString() == widget.livraisonId,
        orElse: () => <String, dynamic>{},
      );
      if (!mounted) return;
      setState(() {
        _livraison = match.isEmpty ? null : match;
        _chargement = false;
      });
      _gererTimerPaiement();
      _chargerCodes();
    }, onError: (_) {
      if (mounted) setState(() => _chargement = false);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timerPaiement?.cancel();
    super.dispose();
  }

  // ── État dérivé ───────────────────────────────────────────────
  String get _statut => _livraison?['statut'] as String? ?? 'en_attente';
  bool get _estPaye => _livraison?['paiement_statut'] == 'paye';
  bool get _collecteVerifiee => _livraison?['code_collecte_verifie'] == true;
  bool get _estTermine => _statut == 'termine' || _statut == 'livre';
  bool get _estAnnule => _statut == 'annule';
  bool get _estRefuse => _statut == 'refuse';
  bool get _acteurAccepte => _statut == 'en_cours' || _statut == 'accepte';
  bool get _enAttentePaiement => _acteurAccepte && !_estPaye;

  String? get _numeroCommande => _livraison?['numero_commande'] as String?;

  // Codes lus dans `livraison_codes` (lisible uniquement par l'acheteur),
  // chargés une seule fois quand la demande devient payée.
  Map<String, String>? _codes;
  bool _chargementCodes = false;
  String? _nonVide(String? v) => (v == null || v.isEmpty) ? null : v;
  String? get _codeCollecte  => _estPaye ? _nonVide(_codes?['code_collecte'])  : null;
  String? get _codeLivraison => _estPaye ? _nonVide(_codes?['code_livraison']) : null;

  Future<void> _chargerCodes() async {
    if (_codes != null || _chargementCodes || !_estPaye) return;
    _chargementCodes = true;
    try {
      final codes = await SupabaseService.getCodesDemande(widget.livraisonId);
      if (mounted && codes != null) setState(() => _codes = codes);
    } catch (e) {
      debugPrint('Chargement des codes : $e');
    } finally {
      _chargementCodes = false;
    }
  }

  int? get _montant => (_livraison?['montant'] as num?)?.toInt();

  // ── Timer de paiement (10 min après acceptation) ──────────────
  void _gererTimerPaiement() {
    if (!_enAttentePaiement) {
      _timerPaiement?.cancel();
      _timerPaiement = null;
      return;
    }
    if (_timerPaiement != null) return; // déjà lancé

    final accepteLe = DateTime.tryParse(_livraison?['date_acceptation']?.toString() ?? '');
    _deadlinePaiement = (accepteLe ?? DateTime.now()).toLocal().add(SupabaseService.delaiPaiement);
    _tick();
    _timerPaiement = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted || _deadlinePaiement == null) return;
    final reste = _deadlinePaiement!.difference(DateTime.now()).inSeconds;
    setState(() => _secondesRestantes = reste < 0 ? 0 : reste);
    if (reste <= 0) {
      _timerPaiement?.cancel();
      _annulerPourDelai();
    }
  }

  Future<void> _annulerPourDelai() async {
    if (_annulationEnCours) return;
    _annulationEnCours = true;
    try {
      await SupabaseService.annulerDemandeNonPayee(widget.livraisonId,
          motif: 'Délai de paiement dépassé');
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Délai de paiement dépassé : la demande a été annulée.'),
        backgroundColor: _red));
  }

  String get _chrono {
    final m = _secondesRestantes ~/ 60;
    final s = (_secondesRestantes % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ── Libellés ──────────────────────────────────────────────────
  Color get _couleurType {
    switch (widget.demande.typeService) {
      case TypeService.livraisonColis: return const Color(0xFF1A56DB);
      case TypeService.envoiColis:     return const Color(0xFF7C3AED);
      case TypeService.chauffeur:      return const Color(0xFF00897B);
      case TypeService.coursierPied:   return const Color(0xFFF59E0B);
    }
  }

  String get _labelStatut {
    if (_estTermine) return 'Livraison terminée';
    if (_estAnnule)  return 'Demande annulée';
    if (_estRefuse)  return 'Demande refusée';
    if (_enAttentePaiement) return 'Acteur trouvé — paiement requis';
    if (_acteurAccepte && _collecteVerifiee) return 'Colis récupéré — en route';
    if (_acteurAccepte) return 'Acteur en route';
    return 'En attente d\'un acteur';
  }

  String get _descStatut {
    if (_estTermine) return 'Votre demande a été réalisée avec succès.';
    if (_estAnnule) {
      return _livraison?['note_refus'] as String? ?? 'Cette demande a été annulée.';
    }
    if (_estRefuse) {
      return 'L\'acteur a refusé la demande. Vous pouvez en créer une nouvelle.';
    }
    if (_enAttentePaiement) {
      return '${widget.nomActeur} a accepté. Payez dans les 10 minutes pour qu\'il se mette en route.';
    }
    if (_acteurAccepte && _collecteVerifiee) {
      return '${widget.nomActeur} a récupéré le colis et arrive chez vous.';
    }
    if (_acteurAccepte) return '${widget.nomActeur} se rend au point de collecte.';
    return 'Nous attendons la réponse de l\'acteur choisi...';
  }

  IconData get _statutIcon {
    if (_estTermine) return Icons.check_circle_rounded;
    if (_estAnnule || _estRefuse) return Icons.cancel_rounded;
    if (_enAttentePaiement) return Icons.payment_rounded;
    if (_collecteVerifiee) return Icons.local_shipping_rounded;
    return Icons.delivery_dining_rounded;
  }

  Color get _couleurStatut {
    if (_estAnnule || _estRefuse) return _red;
    if (_enAttentePaiement) return _orange;
    if (_statut == 'en_attente') return _couleurType;
    return _green;
  }

  // ── Actions ───────────────────────────────────────────────────
  Future<void> _ouvrirPaiement() async {
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => PaiementServiceScreen(
        demande:     widget.demande,
        nomActeur:   widget.nomActeur,
        noteActeur:  widget.noteActeur,
        couleurType: _couleurType,
        livraisonId: widget.livraisonId,
        montant:     _montant,
      )));
    // Au retour, le stream Realtime met l'écran à jour (codes, statut).
  }

  void _copier(String? texte, void Function(bool) setFlag) {
    if (texte == null) return;
    Clipboard.setData(ClipboardData(text: texte));
    setState(() => setFlag(true));
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => setFlag(false));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _couleurType, elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context)),
        title: const Text('Suivi de votre demande',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        centerTitle: true),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _buildStatutCard(),
                const SizedBox(height: 16),
                if (_enAttentePaiement) ...[
                  _buildCartePaiement(),
                  const SizedBox(height: 16),
                ],
                if (_estPaye && _numeroCommande != null) ...[
                  _buildNumeroCommandeCard(),
                  const SizedBox(height: 16),
                ],
                // Code collecte utile tant que le colis n'est pas récupéré
                if (_codeCollecte != null && !_collecteVerifiee && !_estTermine) ...[
                  _buildCodeCollecteCard(),
                  const SizedBox(height: 16),
                ],
                if (_codeLivraison != null && !_estTermine) ...[
                  _buildCodeLivraisonCard(),
                  const SizedBox(height: 16),
                ],
                if (!_estAnnule && !_estRefuse) ...[
                  _buildInfoActeur(),
                  const SizedBox(height: 16),
                ],
                _buildDetailsDemande(),
                const SizedBox(height: 16),
                if (_statut == 'en_attente' || _enAttentePaiement) _buildBoutonAnnuler(),
                if (_estAnnule || _estRefuse || _estTermine) _buildBoutonRetour(),
              ])));
  }

  // ── Carte statut principal ─────────────────────────────────────
  Widget _buildStatutCard() {
    final bool enAttente = _statut == 'en_attente';
    final c = _couleurStatut;
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [c, c.withOpacity(0.7)]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: c.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))]),
      child: Column(children: [
        if (enAttente)
          const SizedBox(height: 32, width: 32,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
        else
          Icon(_statutIcon, color: Colors.white, size: 36),
        const SizedBox(height: 12),
        Text(_labelStatut,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(_descStatut,
            style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
            textAlign: TextAlign.center),
      ]));
  }

  // ── Carte paiement avec compte à rebours ──────────────────────
  Widget _buildCartePaiement() {
    final urgent = _secondesRestantes <= 120;
    final couleurChrono = urgent ? _red : _orange;
    final total = SupabaseService.delaiPaiement.inSeconds;
    final ratio = total == 0 ? 0.0 : (_secondesRestantes / total).clamp(0.0, 1.0);
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: couleurChrono.withOpacity(0.35), width: 1.5),
        boxShadow: [BoxShadow(color: couleurChrono.withOpacity(0.08), blurRadius: 12)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.timer_rounded, color: couleurChrono, size: 22),
          const SizedBox(width: 10),
          const Expanded(child: Text('Temps restant pour payer',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _dark))),
          Text(_chrono, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold,
              color: couleurChrono, fontFeatures: const [FontFeature.tabularFigures()])),
        ]),
        const SizedBox(height: 12),
        ClipRRect(borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: ratio, minHeight: 6,
              backgroundColor: couleurChrono.withOpacity(0.12),
              valueColor: AlwaysStoppedAnimation(couleurChrono))),
        const SizedBox(height: 12),
        if (_montant != null)
          Text('Montant : $_montant FCFA',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _dark)),
        const SizedBox(height: 4),
        const Text('Passé ce délai, la demande est annulée automatiquement.',
            style: TextStyle(color: _grey, fontSize: 11)),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, height: 50,
          child: ElevatedButton.icon(
            onPressed: _secondesRestantes > 0 ? _ouvrirPaiement : null,
            icon: const Icon(Icons.payment_rounded, color: Colors.white),
            label: const Text('Procéder au paiement',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            style: ElevatedButton.styleFrom(backgroundColor: _green,
                disabledBackgroundColor: Colors.grey.shade300,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0))),
      ]));
  }

  // ── Carte numéro de commande ───────────────────────────────────
  Widget _buildNumeroCommandeCard() {
    const blue = Color(0xFF1A56DB);
    return _carteCode(
      couleur: blue,
      icone: Icons.confirmation_number_rounded,
      titre: 'Numéro de commande',
      sousTitre: 'Référence unique de votre livraison',
      contenu: Text(_numeroCommande!,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: blue, letterSpacing: 3)),
      boutons: SizedBox(width: double.infinity, child: ElevatedButton.icon(
        onPressed: () => _copier(_numeroCommande, (v) => _commandeCopiee = v),
        icon: Icon(_commandeCopiee ? Icons.check_rounded : Icons.copy_rounded, size: 16),
        label: Text(_commandeCopiee ? 'Copié !' : 'Copier le numéro', style: const TextStyle(fontSize: 13)),
        style: _styleBoutonPlein(blue))),
    );
  }

  // ── Carte code de collecte (à transmettre à l'expéditeur) ─────
  Widget _buildCodeCollecteCard() {
    return _carteCode(
      couleur: _purple,
      icone: Icons.store_rounded,
      titre: 'Code de collecte',
      sousTitre: 'À transmettre à la personne qui détient le colis',
      contenu: _collecteVisible
          ? Text(_codeCollecte!, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold,
              color: _purple, letterSpacing: 6))
          : const Text('● ● ● ● ● ● ●', style: TextStyle(fontSize: 22, color: _purple, letterSpacing: 4)),
      boutons: _boutonsAfficherCopier(_purple, _collecteVisible,
          () => setState(() => _collecteVisible = !_collecteVisible),
          _collecteCopie, () => _copier(_codeCollecte, (v) => _collecteCopie = v)),
      avertissement: _avertissement(Icons.info_outline_rounded,
          'Envoyez ce code à l\'expéditeur. Il le dictera au livreur, qui le saisira pour confirmer qu\'il a bien récupéré votre colis.'),
    );
  }

  // ── Carte code de livraison (destinataire) ─────────────────────
  Widget _buildCodeLivraisonCard() {
    return _carteCode(
      couleur: _green,
      icone: Icons.lock_rounded,
      titre: 'Code de livraison',
      sousTitre: 'À donner au livreur quand il vous remet le colis',
      contenu: _codeVisible
          ? Text(_codeLivraison!, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold,
              color: _green, letterSpacing: 6))
          : const Text('● ● ● ● ● ● ●', style: TextStyle(fontSize: 22, color: _green, letterSpacing: 4)),
      boutons: _boutonsAfficherCopier(_green, _codeVisible,
          () => setState(() => _codeVisible = !_codeVisible),
          _codeCopie, () => _copier(_codeLivraison, (v) => _codeCopie = v)),
      avertissement: _avertissement(Icons.warning_amber_rounded,
          'Ne partagez ce code qu\'au moment où le livreur vous remet le colis en main propre.'),
    );
  }

  // ── Briques communes des cartes de code ───────────────────────
  Widget _carteCode({
    required Color couleur, required IconData icone, required String titre,
    required String sousTitre, required Widget contenu, required Widget boutons,
    Widget? avertissement,
  }) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: couleur.withOpacity(0.3), width: 1.5),
        boxShadow: [BoxShadow(color: couleur.withOpacity(0.08), blurRadius: 12)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: couleur.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icone, color: couleur, size: 20)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _dark)),
            Text(sousTitre, style: const TextStyle(color: _grey, fontSize: 11)),
          ])),
        ]),
        const SizedBox(height: 16),
        Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(color: couleur.withOpacity(0.06), borderRadius: BorderRadius.circular(12),
              border: Border.all(color: couleur.withOpacity(0.2))),
          child: Center(child: FittedBox(child: contenu))),
        const SizedBox(height: 12),
        boutons,
        if (avertissement != null) ...[const SizedBox(height: 10), avertissement],
      ]));
  }

  Widget _boutonsAfficherCopier(Color c, bool visible, VoidCallback basculer,
      bool copie, VoidCallback copier) {
    return Row(children: [
      Expanded(child: OutlinedButton.icon(
        onPressed: basculer,
        icon: Icon(visible ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 16),
        label: Text(visible ? 'Masquer' : 'Afficher', style: const TextStyle(fontSize: 13)),
        style: OutlinedButton.styleFrom(foregroundColor: c, side: BorderSide(color: c),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(vertical: 10)))),
      const SizedBox(width: 10),
      Expanded(child: ElevatedButton.icon(
        onPressed: copier,
        icon: Icon(copie ? Icons.check_rounded : Icons.copy_rounded, size: 16),
        label: Text(copie ? 'Copié !' : 'Copier', style: const TextStyle(fontSize: 13)),
        style: _styleBoutonPlein(c))),
    ]);
  }

  ButtonStyle _styleBoutonPlein(Color c) => ElevatedButton.styleFrom(
      backgroundColor: c, foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(vertical: 10), elevation: 0);

  Widget _avertissement(IconData icone, String texte) {
    return Container(padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: _orange.withOpacity(0.08), borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _orange.withOpacity(0.2))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icone, color: _orange, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(texte, style: const TextStyle(color: _orange, fontSize: 11, height: 1.4))),
      ]));
  }

  // ── Info acteur ────────────────────────────────────────────────
  Widget _buildInfoActeur() {
    return Container(padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200)),
      child: Row(children: [
        CircleAvatar(radius: 28, backgroundColor: _couleurType.withOpacity(0.1),
          child: Text(widget.nomActeur.isNotEmpty ? widget.nomActeur[0].toUpperCase() : '?',
              style: TextStyle(color: _couleurType, fontSize: 22, fontWeight: FontWeight.bold))),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.nomActeur,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _dark)),
          Row(children: [
            const Icon(Icons.star_rounded, color: _orange, size: 14),
            Text(' ${widget.noteActeur.toStringAsFixed(1)}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
          ]),
          Text(_labelStatut, style: TextStyle(color: _couleurType, fontSize: 12, fontWeight: FontWeight.w500)),
        ])),
        if (_estPaye && !_estTermine)
          Container(padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: _couleurType.withOpacity(0.08), shape: BoxShape.circle),
            child: Icon(Icons.phone_rounded, color: _couleurType, size: 20)),
      ]));
  }

  // ── Détails de la demande ──────────────────────────────────────
  Widget _buildDetailsDemande() {
    final estLivraisonColis = widget.demande.typeService == TypeService.livraisonColis;
    return Container(padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Détails de la demande',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _dark)),
        const SizedBox(height: 12),
        if ((widget.demande.lieuDepartAdresse ?? '').isNotEmpty)
          _ligne(Icons.radio_button_on, estLivraisonColis ? 'Collecte' : 'Départ',
              widget.demande.lieuDepartAdresse!, _couleurType),
        if ((widget.demande.lieuDestinationAdresse ?? '').isNotEmpty)
          _ligne(Icons.location_on_rounded, 'Destination', widget.demande.lieuDestinationAdresse!, Colors.red),
        if (widget.demande.descriptionColis != null)
          _ligne(Icons.inventory_2_outlined, 'Colis', widget.demande.descriptionColis!, _grey),
        if (widget.demande.distanceKm != null)
          _ligne(Icons.route_rounded, 'Distance', '${widget.demande.distanceKm!.toStringAsFixed(1)} km', _grey),
        _ligne(Icons.access_time_rounded, 'Mode',
            widget.demande.estReservation ? 'Réservation' : 'Immédiat', _grey),
        if (_montant != null)
          _ligne(Icons.payments_rounded, 'Montant', '$_montant FCFA', _green),
        if (_estPaye)
          _ligne(Icons.verified_rounded, 'Paiement', 'Payé', _green),
      ]));
  }

  Widget _ligne(IconData icon, String label, String valeur, Color couleur) {
    return Padding(padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: couleur),
        const SizedBox(width: 10),
        SizedBox(width: 80, child: Text(label, style: const TextStyle(color: _grey, fontSize: 12))),
        Expanded(child: Text(valeur,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _dark),
            maxLines: 2, overflow: TextOverflow.ellipsis)),
      ]));
  }

  Widget _buildBoutonAnnuler() {
    return Center(child: TextButton(
      onPressed: () => showDialog(context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Annuler la demande'),
          content: const Text('Voulez-vous vraiment annuler cette demande ?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Non')),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogCtx);
                String? erreur;
                try {
                  erreur = await SupabaseService.annulerDemandeNonPayee(widget.livraisonId);
                } catch (e) {
                  erreur = 'Erreur réseau, réessayez.';
                }
                if (erreur != null) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Annulation impossible : $erreur'), backgroundColor: _red));
                  }
                  return;
                }
                if (mounted) Navigator.pop(context);
              },
              child: const Text('Oui, annuler', style: TextStyle(color: Colors.red))),
          ])),
      child: const Text('Annuler la demande', style: TextStyle(color: Colors.red, fontSize: 13))));
  }

  Widget _buildBoutonRetour() {
    return SizedBox(width: double.infinity, height: 50,
      child: ElevatedButton.icon(
        onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
        icon: const Icon(Icons.home_rounded, color: Colors.white),
        label: const Text('Retour à l\'accueil',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
        style: ElevatedButton.styleFrom(backgroundColor: _couleurType,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0)));
  }
}