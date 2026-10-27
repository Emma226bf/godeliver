import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../widgets/localisation_boutique.dart';
import '../../services/supabase_service.dart';
import '../../Backend/notification_triggers.dart';

const _dark   = Color(0xFF0F172A);
const _grey   = Color(0xFF64748B);
const _bg     = Color(0xFFF0F4FF);
const _white  = Color(0xFFFFFFFF);
const _green  = Color(0xFF16A34A);
const _orange = Color(0xFFF59E0B);
const _blue   = Color(0xFF1A56DB);
const _purple = Color(0xFF7C3AED);
const _red    = Color(0xFFDC2626);

/// Suivi d'une mission côté livreur.
///
///  1. Acceptée, paiement en attente  → ne pas partir (10 min max côté client)
///  2. Payée                          → aller au point B, saisir le code de collecte
///                                       que l'expéditeur dicte
///  3. Collecte vérifiée              → livrer, saisir le code de livraison
///                                       que le destinataire dicte
///  4. Terminée
class SuiviLivraisonScreen extends StatefulWidget {
  final String livraisonId;

  const SuiviLivraisonScreen({super.key, required this.livraisonId});

  @override
  State<SuiviLivraisonScreen> createState() => _SuiviLivraisonScreenState();
}

class _SuiviLivraisonScreenState extends State<SuiviLivraisonScreen> {
  StreamSubscription? _sub;
  Map<String, dynamic>? _livraison;
  bool _chargement = true;

  // ── Saisie du code de collecte (dicté par l'expéditeur au point B)
  final _codeCollecteCtrl = TextEditingController();
  bool _collecteEnCours = false;
  String? _erreurCollecte;
  bool _collecteOkLocal = false; // affichage immédiat avant le retour du stream

  // ── Saisie du code de livraison (dicté par le destinataire au point A)
  final _codeLivraisonCtrl = TextEditingController();
  bool _soumissionEnCours  = false;
  String? _erreurCode;
  bool _codeVerifie        = false;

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
        if (match['statut'] == 'termine' || match['statut'] == 'livre') _codeVerifie = true;
      });
    }, onError: (_) {
      if (mounted) setState(() => _chargement = false);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _codeCollecteCtrl.dispose();
    _codeLivraisonCtrl.dispose();
    super.dispose();
  }

  // ── État dérivé ───────────────────────────────────────────────
  String get _statut => _livraison?['statut'] as String? ?? 'en_attente';

  /// Les anciennes commandes (marketplace) n'ont pas de paiement_statut :
  /// on les considère payées pour ne pas les bloquer.
  bool get _estPaye => _livraison?['paiement_statut'] != 'en_attente';

  /// Seules les demandes de service ont une étape de collecte par code.
  /// Commande marketplace : la boutique remet le colis, on passe directement
  /// à la saisie du code de livraison.
  bool get _collecteRequise => _livraison?['paiement_statut'] != null;

  bool get _collecteVerifiee =>
      !_collecteRequise ||
      _collecteOkLocal ||
      _livraison?['code_collecte_verifie'] == true;

  /// Achat en boutique : c'est la BOUTIQUE qui valide la remise du colis,
  /// en contrôlant le code que le livreur lui présente.
  bool get _estBoutique => _livraison?['nom_boutique'] != null;

  String? get _codeBoutique {
    final c = (_livraison?['code_collecte'] ?? _livraison?['code_pin'])?.toString();
    return (c == null || c.isEmpty) ? null : c;
  }

  bool get _estAnnule => _statut == 'annule' || _statut == 'refuse';

  bool get _missionActive =>
      (_statut == 'en_cours' || _statut == 'accepte') && !_codeVerifie;

  // ── Vérification du code de collecte ──────────────────────────
  Future<void> _verifierCodeCollecte() async {
    final code = _codeCollecteCtrl.text.trim();
    if (code.isEmpty) {
      setState(() => _erreurCollecte = 'Entrez le code donné par l\'expéditeur');
      return;
    }
    setState(() { _collecteEnCours = true; _erreurCollecte = null; });
    try {
      final erreur = await SupabaseService.verifierCodeCollecte(widget.livraisonId, code);
      if (!mounted) return;
      if (erreur == null) {
        setState(() { _collecteOkLocal = true; _collecteEnCours = false; });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Colis récupéré ! Direction le destinataire.'),
            backgroundColor: _green));
      } else {
        // Message du serveur : code incorrect + essais restants, blocage...
        setState(() { _erreurCollecte = erreur; _collecteEnCours = false; });
      }
    } catch (e) {
      if (mounted) setState(() { _erreurCollecte = 'Erreur réseau, réessayez.'; _collecteEnCours = false; });
    }
  }

  // ── Vérification du code de livraison ─────────────────────────
  Future<void> _verifierCodeLivraison() async {
    final code = _codeLivraisonCtrl.text.trim();
    if (code.isEmpty) {
      setState(() => _erreurCode = 'Entrez le code donné par le destinataire');
      return;
    }
    setState(() { _soumissionEnCours = true; _erreurCode = null; });
    try {
      final erreur = await SupabaseService.verifierCodeLivraisonDemande(widget.livraisonId, code);
      if (!mounted) return;
      if (erreur == null) {
        setState(() { _codeVerifie = true; _soumissionEnCours = false; });
        try {
          await NotificationTriggers.livraisonTerminee(widget.livraisonId);
        } catch (_) {}
        if (!mounted) return;
        _showDialogSucces();
      } else {
        setState(() { _erreurCode = erreur; _soumissionEnCours = false; });
      }
    } catch (e) {
      if (mounted) setState(() { _erreurCode = 'Erreur réseau, réessayez.'; _soumissionEnCours = false; });
    }
  }

  void _showDialogSucces() {
    showDialog(context: context, barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(mainAxisSize: MainAxisSize.min, children: const [
          Icon(Icons.check_circle_rounded, color: _green, size: 72),
          SizedBox(height: 16),
          Text('Livraison confirmée !',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: _dark),
              textAlign: TextAlign.center),
          SizedBox(height: 8),
          Text('Le colis a été remis au destinataire. Votre mission est terminée.',
              style: TextStyle(color: _grey, fontSize: 13), textAlign: TextAlign.center),
        ]),
        actions: [
          SizedBox(width: double.infinity,
            child: ElevatedButton(
              onPressed: () { Navigator.pop(dialogCtx); Navigator.pop(context); },
              style: ElevatedButton.styleFrom(backgroundColor: _green, elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('Terminer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))))
        ]));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _blue, elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context)),
        title: const Text('Mission en cours',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        centerTitle: true),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _buildStatutPrincipal(),
                const SizedBox(height: 16),
                if (!_estAnnule) ...[
                  _buildEtapes(),
                  const SizedBox(height: 16),
                ],
                _buildDetailsCommande(),
                const SizedBox(height: 16),
                // Achat boutique : où récupérer le colis (carte + itinéraire)
                if (_estBoutique && _missionActive && !_collecteVerifiee) ...[
                  const Text('Boutique où récupérer le colis',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _dark)),
                  const SizedBox(height: 8),
                  LocalisationBoutique(boutiqueId: _livraison!['nom_boutique'].toString()),
                  const SizedBox(height: 16),
                ],
                if (_missionActive && _estPaye && !_collecteVerifiee)
                  _estBoutique ? _buildSectionCodeBoutique() : _buildSectionCodeCollecte(),
                if (_missionActive && _estPaye && _collecteVerifiee)
                  _buildSectionCodeLivraison(),
                if (_codeVerifie)
                  _buildMissionTerminee(),
                const SizedBox(height: 20),
              ])));
  }

  // ── Statut principal ───────────────────────────────────────────
  Widget _buildStatutPrincipal() {
    String titre, desc;
    IconData icone;
    Color couleur;

    if (_codeVerifie) {
      titre = 'Mission terminée !';
      desc = 'Le colis a été livré avec succès.';
      icone = Icons.check_circle_rounded;
      couleur = _green;
    } else if (_estAnnule) {
      titre = 'Mission annulée';
      desc = _livraison?['note_refus'] as String? ?? 'Cette demande a été annulée.';
      icone = Icons.cancel_rounded;
      couleur = _red;
    } else if (_missionActive && !_estPaye) {
      titre = 'En attente du paiement du client';
      desc = 'Ne partez pas encore : le client a 10 minutes pour payer.';
      icone = Icons.hourglass_top_rounded;
      couleur = _orange;
    } else if (_collecteVerifiee && !_collecteRequise) {
      titre = 'En route vers le client';
      desc = 'À la remise, demandez son code de livraison au client.';
      icone = Icons.local_shipping_rounded;
      couleur = _blue;
    } else if (_collecteVerifiee) {
      titre = 'Colis récupéré — En route';
      desc = 'Rendez-vous chez le destinataire.';
      icone = Icons.local_shipping_rounded;
      couleur = _blue;
    } else if (_missionActive && _estBoutique) {
      titre = 'Paiement reçu — Allez à la boutique';
      desc = 'Présentez votre code à la boutique : elle le contrôle et vous remet le colis.';
      icone = Icons.storefront_rounded;
      couleur = _blue;
    } else if (_missionActive) {
      titre = 'Paiement reçu — Allez au point de collecte';
      desc = 'Récupérez le colis chez l\'expéditeur.';
      icone = Icons.delivery_dining_rounded;
      couleur = _blue;
    } else {
      titre = 'En attente';
      desc = 'La mission va démarrer...';
      icone = Icons.hourglass_bottom_rounded;
      couleur = _grey;
    }

    return Container(
      width: double.infinity, padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [couleur, couleur.withOpacity(0.7)]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: couleur.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))]),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
          child: Icon(icone, color: Colors.white, size: 32)),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titre, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Text(desc, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
        ])),
      ]));
  }

  // ── Étapes visuelles ───────────────────────────────────────────
  Widget _buildEtapes() {
    final etapes = [
      _Etape('Mission acceptée',         Icons.check_rounded,          true),
      _Etape('Paiement client confirmé', Icons.payments_rounded,       _estPaye),
      _Etape(_estBoutique ? 'Colis remis par la boutique' : 'Colis récupéré',
                                         Icons.store_rounded,          _collecteVerifiee),
      _Etape('Livraison effectuée',      Icons.location_on_rounded,    _codeVerifie),
    ];

    return Container(padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200)),
      child: Column(children: etapes.asMap().entries.map((entry) {
        final i = entry.key;
        final e = entry.value;
        final derniere = i == etapes.length - 1;
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(children: [
            Container(width: 28, height: 28,
              decoration: BoxDecoration(
                color: e.active ? _blue : Colors.grey.shade200, shape: BoxShape.circle),
              child: Icon(e.icone, color: e.active ? Colors.white : Colors.grey.shade400, size: 14)),
            if (!derniere)
              Container(width: 2, height: 28,
                  color: e.active ? _blue.withOpacity(0.3) : Colors.grey.shade200),
          ]),
          const SizedBox(width: 12),
          Expanded(child: Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 16),
            child: Text(e.label,
                style: TextStyle(
                    fontSize: 13, fontWeight: e.active ? FontWeight.bold : FontWeight.normal,
                    color: e.active ? _dark : _grey)))),
        ]);
      }).toList()));
  }

  // ── Détails commande ───────────────────────────────────────────
  Widget _buildDetailsCommande() {
    final numero      = _livraison?['numero_commande'] as String?;
    final nom         = _livraison?['nom_expediteur']  as String?;
    final tel         = _livraison?['tel_expediteur']  as String?;
    final adresseB    = (_livraison?['adresse_collecte'] ?? _livraison?['adresse_depart']) as String?;
    final adresseA    = _livraison?['adresse_arrivee']  as String?;
    final natureColis = _livraison?['nature_colis']     as String?;
    final montant     = _livraison?['frais_livraison'] ?? _livraison?['montant'];
    final distance    = (_livraison?['distance_km'] as num?)?.toDouble();
    final nomDest     = (_livraison?['nom_destinataire'] ?? _livraison?['acheteur_nom'])?.toString();
    final telDest     = (_livraison?['tel_destinataire'] ?? _livraison?['acheteur_tel'])?.toString();

    return Container(padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Détails de la mission',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _dark)),
        const SizedBox(height: 12),
        if (numero != null)      _infoLigne(Icons.confirmation_number_rounded, 'N° commande', numero, _blue),
        if (nom != null)         _infoLigne(Icons.store_rounded,       'Expéditeur',         nom,      _blue),
        if (tel != null)         _infoLigne(Icons.phone_rounded,       'Tél. expéditeur',    tel,      _blue),
        if ((adresseB ?? '').isNotEmpty)
                                 _infoLigne(Icons.place_rounded,       'Point collecte (B)', adresseB!, _purple),
        if ((adresseA ?? '').isNotEmpty)
                                 _infoLigne(Icons.location_on_rounded, 'Destinataire (A)',   adresseA!, Colors.red),
        if ((nomDest ?? '').isNotEmpty)
                                 _infoLigne(Icons.person_pin_circle_rounded, 'Reçoit le colis', nomDest!, Colors.red),
        if ((telDest ?? '').isNotEmpty)
                                 _infoLigne(Icons.phone_rounded,       'Tél. destinataire',  telDest!, Colors.red),
        if (distance != null && distance > 0)
                                 _infoLigne(Icons.route_rounded,       'Distance',
                                     '${distance.toStringAsFixed(1)} km', _grey),
        if (natureColis != null) _infoLigne(Icons.inventory_2_outlined,'Nature du colis',    natureColis, _grey),
        if (montant != null)     _infoLigne(Icons.payments_rounded,    'Course',             '$montant FCFA', _green),
        if ((telDest ?? '').isNotEmpty && !_estAnnule && !_codeVerifie) ...[
          const SizedBox(height: 4),
          SizedBox(width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _appeler(telDest!),
              icon: const Icon(Icons.call_rounded, size: 18),
              label: Text('Appeler ${(nomDest ?? '').isNotEmpty ? nomDest : 'le destinataire'}'),
              style: OutlinedButton.styleFrom(foregroundColor: _green,
                  side: const BorderSide(color: _green),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
        ],
      ]));
  }

  Future<void> _appeler(String numero) async {
    final propre = numero.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(scheme: 'tel', path: propre);
    try {
      if (!await launchUrl(uri)) throw Exception();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Impossible de lancer l\'appel. Numéro : $numero')));
    }
  }

  Widget _infoLigne(IconData icon, String label, String val, Color couleur) {
    return Padding(padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: couleur),
        const SizedBox(width: 10),
        SizedBox(width: 110, child: Text(label, style: const TextStyle(color: _grey, fontSize: 12))),
        Expanded(child: Text(val,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _dark),
            maxLines: 2, overflow: TextOverflow.ellipsis)),
      ]));
  }

  // ── Achat boutique : code à PRÉSENTER (la boutique le contrôle) ─
  Widget _buildSectionCodeBoutique() {
    final code = _codeBoutique;
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _purple.withOpacity(0.3), width: 1.5)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: _purple.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.storefront_rounded, color: _purple, size: 20)),
          const SizedBox(width: 12),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Code à présenter à la boutique',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _dark)),
            Text('La boutique le saisit pour vous remettre le colis',
                style: TextStyle(color: _grey, fontSize: 11)),
          ])),
        ]),
        const SizedBox(height: 16),
        Container(
          width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(color: _purple.withOpacity(0.06), borderRadius: BorderRadius.circular(12)),
          child: Center(child: Text(code ?? '—',
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: _purple, letterSpacing: 6)))),
        const SizedBox(height: 14),
        Row(children: const [
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: _purple)),
          SizedBox(width: 10),
          Expanded(child: Text('En attente de la validation par la boutique… '
              'Cet écran se met à jour tout seul.',
              style: TextStyle(color: _grey, fontSize: 12))),
        ]),
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: _green.withOpacity(0.07), borderRadius: BorderRadius.circular(8)),
          child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lock_clock_outlined, color: _green, size: 16),
            SizedBox(width: 8),
            Expanded(child: Text('Le client a payé : l\'argent est bloqué chez GoDeliver. '
                'Vos frais vous sont versés dès que vous saisissez le code de livraison du client.',
                style: TextStyle(color: _green, fontSize: 11, height: 1.4))),
          ])),
      ]));
  }

  // ── Saisie d'un code (collecte ou livraison) ──────────────────
  Widget _sectionSaisieCode({
    required Color couleur,
    required IconData icone,
    required String titre,
    required String sousTitre,
    required String avertissement,
    required TextEditingController controller,
    required bool numerique,
    required String? erreur,
    required bool enCours,
    required String libelleBouton,
    required VoidCallback onValider,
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
        Container(padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: _orange.withOpacity(0.07), borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _orange.withOpacity(0.2))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.warning_amber_rounded, color: _orange, size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text(avertissement,
                style: const TextStyle(color: _orange, fontSize: 11, height: 1.4))),
          ])),
        const SizedBox(height: 14),
        TextField(
          controller: controller,
          keyboardType: numerique ? TextInputType.number : TextInputType.text,
          textCapitalization: numerique ? TextCapitalization.none : TextCapitalization.characters,
          autocorrect: false,
          maxLength: 7,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 8, color: _dark),
          decoration: InputDecoration(
            hintText: '-------',
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 24, letterSpacing: 8),
            counterText: '',
            errorText: erreur,
            errorMaxLines: 3,
            filled: true, fillColor: _bg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: couleur, width: 2)),
            contentPadding: const EdgeInsets.symmetric(vertical: 16))),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, height: 50,
          child: ElevatedButton(
            onPressed: enCours ? null : onValider,
            style: ElevatedButton.styleFrom(backgroundColor: couleur, elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                disabledBackgroundColor: couleur.withOpacity(0.5)),
            child: enCours
                ? const SizedBox(width: 22, height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(libelleBouton,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)))),
      ]));
  }

  Widget _buildSectionCodeCollecte() => _sectionSaisieCode(
        couleur: _purple,
        icone: Icons.key_rounded,
        titre: 'Récupérer le colis',
        sousTitre: 'Demandez à l\'expéditeur de vous dicter le code de collecte',
        avertissement: 'Le client a envoyé ce code à l\'expéditeur. Ne prenez le colis qu\'une fois le code validé.',
        controller: _codeCollecteCtrl,
        numerique: false,
        erreur: _erreurCollecte,
        enCours: _collecteEnCours,
        libelleBouton: 'Valider la collecte',
        onValider: _verifierCodeCollecte,
      );

  Widget _buildSectionCodeLivraison() => _sectionSaisieCode(
        couleur: _green,
        icone: Icons.lock_open_rounded,
        titre: 'Confirmer la livraison',
        sousTitre: 'Demandez au destinataire de vous dicter son code de livraison',
        avertissement: 'Seul le destinataire possède ce code. Demandez-le au moment de la remise du colis.',
        controller: _codeLivraisonCtrl,
        numerique: true,
        erreur: _erreurCode,
        enCours: _soumissionEnCours,
        libelleBouton: 'Valider la livraison',
        onValider: _verifierCodeLivraison,
      );

  // ── Mission terminée ────────────────────────────────────────────
  Widget _buildMissionTerminee() {
    return Container(width: double.infinity, padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _green.withOpacity(0.06), borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _green.withOpacity(0.25))),
      child: Column(children: [
        const Icon(Icons.check_circle_rounded, color: _green, size: 56),
        const SizedBox(height: 12),
        const Text('Mission accomplie !',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: _dark)),
        const SizedBox(height: 6),
        const Text('La livraison a été confirmée avec succès. Votre paiement a été crédité.',
            style: TextStyle(color: _grey, fontSize: 13), textAlign: TextAlign.center),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: ElevatedButton.styleFrom(backgroundColor: _green, elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12)),
          child: const Text('Retour à l\'accueil',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
      ]));
  }
}

class _Etape {
  final String label;
  final IconData icone;
  final bool active;
  const _Etape(this.label, this.icone, this.active);
}
