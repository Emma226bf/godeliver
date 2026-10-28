import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../Backend/notification_model.dart';
import '../../Backend/notification_repository.dart';
import '../../services/supabase_service.dart';
import 'receipt_screen.dart';

const _bleu   = Color(0xFF1A56DB);
const _dark   = Color(0xFF0F172A);
const _grey   = Color(0xFF64748B);
const _bg     = Color(0xFFF0F4FF);
const _green  = Color(0xFF16A34A);
const _orange = Color(0xFFF59E0B);
const _red    = Color(0xFFDC2626);

const _motifDelai = 'Délai de paiement dépassé';

/// Suivi d'un ACHAT EN BOUTIQUE livré, côté acheteur.
/// Même procédure que « Me faire livrer un colis » :
///  1. en_attente                → on attend la réponse du livreur
///  2. livreur accepte           → 10 min pour payer
///     refus / délai dépassé     → l'acheteur choisit un autre livreur
///  3. payé                      → argent bloqué chez GoDeliver, code de livraison affiché
///  4. la boutique remet le colis au livreur (code contrôlé par la boutique)
///  5. l'acheteur donne son code au livreur → livré, argent versé
class SuiviCommandeScreen extends StatefulWidget {
  final String livraisonId;
  const SuiviCommandeScreen({super.key, required this.livraisonId});

  @override
  State<SuiviCommandeScreen> createState() => _SuiviCommandeScreenState();
}

class _SuiviCommandeScreenState extends State<SuiviCommandeScreen> {
  static const List<Map<String, dynamic>> _moyens = [
    {'code': 'orange_money',   'label': 'Orange Money',   'mobile': true},
    {'code': 'moov_money',     'label': 'Moov Money',     'mobile': true},
    {'code': 'telecel_money',  'label': 'Télécel Money',  'mobile': true},
    {'code': 'wave',           'label': 'Wave',           'mobile': true},
    {'code': 'sank_money',     'label': 'Sank Money',     'mobile': true},
    {'code': 'coris_money',    'label': 'Coris Money',    'mobile': true},
    {'code': 'carte_bancaire', 'label': 'Carte bancaire', 'mobile': false},
  ];

  StreamSubscription? _sub;
  Map<String, dynamic>? _c;
  bool _chargement = true;

  bool _aDejaNote = false;  // true si l'acheteur a déjà noté cette commande
  bool _noteEnvoyee = false; // true après envoi réussi dans la session

  Map<String, dynamic>? _boutique;
  Map<String, String>? _codes;
  bool _chargementCodes = false;
  bool _codeVisible = false;
  bool _codeCopie = false;

  Timer? _timer;
  DateTime? _deadline;
  int _secondes = 0;
  bool _expirationEnCours = false;

  String _moyen = 'orange_money';
  final _numeroCtrl = TextEditingController();
  bool _paiementEnCours = false;
  bool _actionEnCours = false;

  @override
  void initState() {
    super.initState();
    _sub = SupabaseService.streamCommande(widget.livraisonId).listen((row) {
      if (!mounted) return;
      setState(() {
        _c = row;
        _chargement = false;
      });
      _gererTimer();
      _chargerCodes();
      _chargerBoutique();
      _verifierSiDejaNote();
    }, onError: (_) {
      if (mounted) setState(() => _chargement = false);
    });
  }

  Future<void> _verifierSiDejaNote() async {
    if (_aDejaNote || _noteEnvoyee) return;
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      final row = await SupabaseService.client
          .from('avis_livreurs')
          .select('id')
          .eq('commande_id', widget.livraisonId)
          .eq('acheteur_id', userId)
          .maybeSingle();
      if (mounted && row != null) setState(() => _aDejaNote = true);
    } catch (_) {}
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    _numeroCtrl.dispose();
    super.dispose();
  }

  // ── État dérivé ─────────────────────────────────────────────────
  String get _statut => _c?['statut']?.toString() ?? 'en_attente';
  bool get _estPaye => _c?['paiement_statut'] == 'paye';
  bool get _collecte => _c?['code_collecte_verifie'] == true;
  bool get _estTermine =>
      _statut == 'termine' ||
      _statut == 'terminé' ||
      _statut == 'livre' ||
      _statut == 'livré' ||
      _statut == 'delivered';
  bool get _accepte => _statut == 'en_cours' || _statut == 'accepte';
  bool get _refuse => _statut == 'refuse' || _statut == 'refusee';
  bool get _annuleDelai => _statut == 'annule' && _c?['note_refus'] == _motifDelai;
  bool get _annuleDefinitif => _statut == 'annule' && !_annuleDelai;
  bool get _delaiLocalDepasse => _accepte && !_estPaye && _deadline != null && _secondes <= 0;
  bool get _attentePaiement => _accepte && !_estPaye && !_delaiLocalDepasse;
  bool get _choisirAutreLivreur => !_estPaye && (_refuse || _annuleDelai || _delaiLocalDepasse);
  bool get _attenteLivreur => _statut == 'en_attente' && !_estPaye;

  String get _nomLivreur {
    final n = _c?['livreur_nom']?.toString();
    return (n == null || n.isEmpty) ? 'le livreur' : n;
  }

  int get _total => ((_c?['montant_total'] ?? _c?['montant'] ?? 0) as num).toInt();
  int get _frais => ((_c?['frais_livraison'] ?? 0) as num).toInt();

  String _prix(num v) {
    final s = v.toInt().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
      b.write(s[i]);
    }
    return '$b FCFA';
  }

  // ── Chargements ─────────────────────────────────────────────────
  Future<void> _chargerCodes() async {
    if (_codes != null || _chargementCodes || !_estPaye) return;
    _chargementCodes = true;
    try {
      final codes = await SupabaseService.getCodesDemande(widget.livraisonId);
      if (mounted && codes != null) setState(() => _codes = codes);
    } catch (e) {
      debugPrint('Codes commande : $e');
    } finally {
      _chargementCodes = false;
    }
  }

  Future<void>? _boutiqueEnCours;
  Future<void> _chargerBoutique() {
    final id = _c?['nom_boutique']?.toString();
    if (id == null || id.isEmpty) return Future.value();
    return _boutiqueEnCours ??= () async {
      try {
        final row = await SupabaseService.client
            .from('shops').select('*').eq('id', id).maybeSingle();
        if (mounted && row != null) setState(() => _boutique = row);
      } catch (_) {}
    }();
  }

  String get _nomBoutique {
    final b = _boutique;
    final n = (b?['name'] ?? b?['nom'] ?? b?['shop_name'])?.toString();
    return (n == null || n.isEmpty) ? 'Boutique GoDeliver' : n;
  }

  // ── Délai de paiement (10 min après acceptation) ────────────────
  void _gererTimer() {
    if (!_accepte || _estPaye) {
      _timer?.cancel();
      _timer = null;
      _deadline = null;
      return;
    }
    if (_timer != null) return;
    final accepteLe = DateTime.tryParse(_c?['date_acceptation']?.toString() ?? '');
    _deadline = (accepteLe ?? DateTime.now()).toLocal().add(SupabaseService.delaiPaiement);
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted || _deadline == null) return;
    final reste = _deadline!.difference(DateTime.now()).inSeconds;
    setState(() => _secondes = reste < 0 ? 0 : reste);
    if (reste <= 0) {
      _timer?.cancel();
      _expirer();
    }
  }

  /// Délai dépassé : le livreur est libéré, l'acheteur en choisit un autre.
  Future<void> _expirer() async {
    if (_expirationEnCours) return;
    _expirationEnCours = true;
    try {
      await SupabaseService.annulerDemandeNonPayee(widget.livraisonId, motif: _motifDelai);
    } catch (_) {}
  }

  String get _chrono =>
      '${_secondes ~/ 60}:${(_secondes % 60).toString().padLeft(2, '0')}';

  // ── Actions ─────────────────────────────────────────────────────
  void _snack(String m, {Color couleur = _red}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(m), backgroundColor: couleur, behavior: SnackBarBehavior.floating));
  }

  Future<void> _payer() async {
    final moyen = _moyens.firstWhere((m) => m['code'] == _moyen);
    if (moyen['mobile'] == true && _numeroCtrl.text.trim().length < 8) {
      _snack('Saisissez votre numéro ${moyen['label']}');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer le paiement'),
        content: Text('Payer ${_prix(_total)} avec ${moyen['label']} ?\n\n'
            'L\'argent reste bloqué chez GoDeliver jusqu\'à ce que vous donniez '
            'votre code de livraison au livreur.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Payer')),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _paiementEnCours = true);
    try {
      final codes = await SupabaseService.confirmerPaiementDemande(
          widget.livraisonId, moyenPaiement: _moyen);
      if (!mounted) return;
      setState(() => _codes = {
            'code_collecte': codes['code_collecte'] ?? '',
            'code_livraison': codes['code_livraison'] ?? '',
          });
      _snack('Paiement confirmé. Le livreur va chercher votre commande.', couleur: _green);
      _prevenirVendeur(codes['numero_commande']);
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _paiementEnCours = false);
    }
  }

  /// La boutique n'est prévenue qu'une fois la commande payée.
  Future<void> _prevenirVendeur(String? numero) async {
    try {
      await _chargerBoutique();
      final owner = _boutique?['owner_id']?.toString();
      if (owner == null || owner.isEmpty) return;
      await NotificationRepository.envoyer(
        userId: owner,
        titre: 'Commande payée : à préparer 🛍️',
        corps: 'Commande ${numero ?? ''} de ${_prix(_total - _frais)} payée. '
            'Préparez-la : le livreur $_nomLivreur viendra la chercher avec un code.',
        type: NotifType.commandePayee,
        referenceId: widget.livraisonId,
      );
    } catch (e) {
      debugPrint('Notification vendeur : $e');
    }
  }

  Future<void> _changerLivreur() async {
    final choix = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ChoixLivreurSheet(exclure: _c?['livreur_id']?.toString()),
    );
    if (choix == null || !mounted) return;
    final id = choix['id'].toString();
    final nom = '${choix['first_name'] ?? ''} ${choix['last_name'] ?? ''}'.trim();
    setState(() => _actionEnCours = true);
    String? erreur;
    try {
      erreur = await SupabaseService.changerLivreurCommande(
          widget.livraisonId, id, nom.isEmpty ? 'Livreur' : nom);
    } catch (e) {
      erreur = 'Erreur réseau, réessayez.';
    }
    if (!mounted) return;
    setState(() => _actionEnCours = false);
    if (erreur != null) {
      _snack(erreur);
      return;
    }
    _timer?.cancel();
    _timer = null;
    _deadline = null;
    _expirationEnCours = false;
    _snack('Demande envoyée à ${nom.isEmpty ? 'ce livreur' : nom}.', couleur: _green);
    try {
      await NotificationRepository.envoyer(
        userId: id,
        titre: 'Nouvelle course boutique 📦',
        corps: 'Une commande vous est proposée. Livraison : ${_c?['adresse_arrivee'] ?? ''}. '
            'Acceptez-la : le client paiera ensuite.',
        type: NotifType.nouvelleDemande,
        referenceId: widget.livraisonId,
      );
    } catch (_) {}
  }

  Future<void> _annuler() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler la commande'),
        content: const Text('Voulez-vous vraiment annuler cette commande ? Vous n\'avez rien payé.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Non')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Oui, annuler', style: TextStyle(color: _red))),
        ],
      ),
    );
    if (ok != true) return;
    String? erreur;
    try {
      erreur = await SupabaseService.annulerDemandeNonPayee(widget.livraisonId,
          motif: 'Annulée par le client');
    } catch (_) {
      erreur = 'Erreur réseau, réessayez.';
    }
    if (erreur != null) _snack('Annulation impossible : $erreur');
  }

  // ── Notation livreur ────────────────────────────────────────────
  Future<void> _noterLivreur() async {
    final c = _c;
    if (c == null) return;
    final livreurId = c['livreur_id']?.toString();
    if (livreurId == null || livreurId.isEmpty) {
      _snack('Livreur introuvable.', couleur: _orange);
      return;
    }
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => _DialogNotation(nomLivreur: _nomLivreur, commandeId: widget.livraisonId, livreurId: livreurId),
    );
    if (result != null) {
      setState(() => _noteEnvoyee = true);
    }
  }

  void _ouvrirRecu() {
    final c = _c;
    if (c == null) return;
    final articles = <ReceiptItem>[];
    var sousTotal = 0;
    final brut = c['articles'];
    if (brut is List) {
      for (final a in brut) {
        if (a is! Map) continue;
        final prix = (a['price'] as num?)?.toInt() ?? 0;
        final qte = (a['quantity'] as num?)?.toInt() ?? 1;
        sousTotal += prix * qte;
        articles.add(ReceiptItem(
            nom: a['name']?.toString() ?? 'Article', detail: '', prix: prix, quantite: qte));
      }
    }
    final moyen = _moyens.firstWhere((m) => m['code'] == c['moyen_paiement'],
        orElse: () => {'label': c['moyen_paiement']?.toString() ?? '—'});
    final remise = (sousTotal + _frais - _total).clamp(0, 1 << 31);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReceiptScreen(
          data: ReceiptData(
            numeroCommande: c['numero_commande']?.toString() ?? '',
            codePIN: '',
            codeReception: _codes?['code_livraison'] ?? '',
            heuresPaiement:
                DateTime.tryParse(c['date_paiement']?.toString() ?? '')?.toLocal() ?? DateTime.now(),
            acheteurNom: c['acheteur_nom']?.toString() ?? 'Acheteur',
            acheteurTel: c['acheteur_tel']?.toString() ?? '-',
            boutique: _nomBoutique,
            livreurNom: _nomLivreur,
            adresseLivraison: c['adresse_arrivee']?.toString() ?? '',
            modePaiement: moyen['label'].toString(),
            articles: articles,
            sousTotal: sousTotal,
            remise: remise,
            fraisLivraison: _frais,
            total: _total,
          ),
        ),
      ),
    );
  }

  // ── Affichage ───────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bleu,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Suivi de ma commande',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        centerTitle: true,
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _c == null
              ? const Center(child: Text('Commande introuvable'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _carteStatut(),
                    const SizedBox(height: 16),
                    if (_attentePaiement) ...[_cartePaiement(), const SizedBox(height: 16)],
                    if (_choisirAutreLivreur) ...[_carteAutreLivreur(), const SizedBox(height: 16)],
                    if (_estPaye && !_estTermine) ...[
                      _carteArgentBloque(),
                      const SizedBox(height: 16),
                      _carteCodeLivraison(),
                      const SizedBox(height: 16),
                    ],
                    _carteDetails(),
                    const SizedBox(height: 16),
                    if (_estPaye)
                      OutlinedButton.icon(
                        onPressed: _ouvrirRecu,
                        icon: const Icon(Icons.receipt_long_rounded),
                        label: const Text('Voir le reçu'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _bleu,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    if (_estTermine && !_aDejaNote && !_noteEnvoyee) ...[
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _noterLivreur,
                        icon: const Icon(Icons.star_rounded, color: Colors.white),
                        label: const Text('Noter le livreur'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF59E0B),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 2,
                        ),
                      ),
                    ],
                    if (_estTermine && (_aDejaNote || _noteEnvoyee)) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
                          Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 18),
                          SizedBox(width: 6),
                          Text('Merci pour votre évaluation !',
                              style: TextStyle(color: Color(0xFF92400E), fontWeight: FontWeight.w600, fontSize: 13)),
                        ]),
                      ),
                    ],
                    if (_attenteLivreur) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _actionEnCours ? null : _changerLivreur,
                        icon: const Icon(Icons.swap_horiz_rounded),
                        label: const Text('Choisir un autre livreur'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _bleu,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ],
                    if (!_estPaye && !_annuleDefinitif && !_estTermine)
                      TextButton(
                        onPressed: _annuler,
                        child: const Text('Annuler la commande', style: TextStyle(color: _red)),
                      ),
                  ]),
                ),
    );
  }

  Widget _carteStatut() {
    late final String titre;
    late final String texte;
    late final IconData icone;
    late final Color couleur;
    var attente = false;
    if (_estTermine) {
      titre = 'Commande livrée';
      texte = 'Merci ! La boutique et le livreur ont été payés.';
      icone = Icons.check_circle_rounded;
      couleur = _green;
    } else if (_annuleDefinitif) {
      titre = 'Commande annulée';
      texte = _c?['note_refus']?.toString() ?? 'Cette commande a été annulée.';
      icone = Icons.cancel_rounded;
      couleur = _red;
    } else if (_choisirAutreLivreur) {
      titre = _refuse ? 'Le livreur a refusé' : 'Délai de paiement dépassé';
      texte = 'Votre commande est conservée. Choisissez un autre livreur.';
      icone = Icons.person_search_rounded;
      couleur = _orange;
    } else if (_attentePaiement) {
      titre = 'Livreur trouvé — paiement requis';
      texte = '$_nomLivreur a accepté. Payez dans les 10 minutes pour qu\'il aille chercher votre commande.';
      icone = Icons.payment_rounded;
      couleur = _orange;
    } else if (_estPaye && _collecte) {
      titre = 'Colis récupéré — en route';
      texte = '$_nomLivreur a récupéré votre commande et arrive chez vous.';
      icone = Icons.local_shipping_rounded;
      couleur = _green;
    } else if (_estPaye) {
      titre = 'Payé — le livreur va à la boutique';
      texte = '$_nomLivreur se rend chez $_nomBoutique pour récupérer votre commande.';
      icone = Icons.storefront_rounded;
      couleur = _green;
    } else {
      attente = true;
      icone = Icons.hourglass_top_rounded;
      couleur = _bleu;
      titre = _c?['livreur_id'] == null ? 'Recherche d\'un livreur' : 'En attente du livreur';
      texte = _c?['livreur_id'] == null
          ? 'Votre commande est proposée aux livreurs disponibles.'
          : 'Nous attendons la réponse de $_nomLivreur. Vous ne payez qu\'après son acceptation.';
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [couleur, couleur.withValues(alpha: 0.75)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(children: [
        attente
            ? const SizedBox(
                width: 32, height: 32,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
            : Icon(icone, color: Colors.white, size: 36),
        const SizedBox(height: 12),
        Text(titre,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 6),
        Text(texte,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4)),
      ]),
    );
  }

  Widget _carte({required Widget child, Color bord = const Color(0xFFE5E7EB)}) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: bord, width: 1.3),
        ),
        child: child,
      );

  Widget _cartePaiement() {
    final urgent = _secondes <= 120;
    final cc = urgent ? _red : _orange;
    final total = SupabaseService.delaiPaiement.inSeconds;
    final mobile = _moyens.firstWhere((m) => m['code'] == _moyen)['mobile'] == true;
    return _carte(
      bord: cc.withValues(alpha: 0.4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.timer_rounded, color: cc),
          const SizedBox(width: 10),
          const Expanded(
              child: Text('Temps restant pour payer',
                  style: TextStyle(fontWeight: FontWeight.bold, color: _dark))),
          Text(_chrono,
              style: TextStyle(
                  fontSize: 24, fontWeight: FontWeight.bold, color: cc,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : (_secondes / total).clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: cc.withValues(alpha: 0.12),
            valueColor: AlwaysStoppedAnimation(cc),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Moyen de paiement', style: TextStyle(fontSize: 12, color: _grey)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _moyens.map((m) {
            final sel = m['code'] == _moyen;
            return ChoiceChip(
              label: Text(m['label'] as String),
              selected: sel,
              onSelected: (_) => setState(() => _moyen = m['code'] as String),
              selectedColor: _bleu.withValues(alpha: 0.12),
              labelStyle: TextStyle(
                  color: sel ? _bleu : _dark, fontWeight: sel ? FontWeight.bold : FontWeight.normal),
            );
          }).toList(),
        ),
        if (mobile) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _numeroCtrl,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 8,
            decoration: InputDecoration(
              counterText: '',
              labelText: 'Numéro de paiement',
              hintText: 'Ex. 70000000',
              prefixIcon: const Icon(Icons.phone_android_rounded),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
        const SizedBox(height: 14),
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: (_secondes > 0 && !_paiementEnCours) ? _payer : null,
            icon: _paiementEnCours
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.lock_rounded, color: Colors.white),
            label: Text('Payer ${_prix(_total)}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _green,
              disabledBackgroundColor: Colors.grey.shade300,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Passé ce délai, le livreur est libéré et vous pourrez en choisir un autre.',
          style: TextStyle(color: _grey, fontSize: 11),
        ),
      ]),
    );
  }

  Widget _carteAutreLivreur() {
    return _carte(
      bord: _orange.withValues(alpha: 0.4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Votre commande n\'est pas perdue',
            style: TextStyle(fontWeight: FontWeight.bold, color: _dark)),
        const SizedBox(height: 6),
        const Text('Vous n\'avez rien payé. Choisissez un autre livreur disponible : '
            'il recevra la demande et vous paierez après son acceptation.',
            style: TextStyle(color: _grey, fontSize: 12.5, height: 1.4)),
        const SizedBox(height: 14),
        SizedBox(
          height: 48,
          child: ElevatedButton.icon(
            onPressed: _actionEnCours ? null : _changerLivreur,
            icon: const Icon(Icons.person_search_rounded, color: Colors.white),
            label: const Text('Choisir un autre livreur',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _bleu,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _carteArgentBloque() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _green.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _green.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        const Icon(Icons.verified_user_rounded, color: _green),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            '${_prix(_total)} sécurisés par GoDeliver. La boutique et le livreur ne seront '
            'payés qu\'au moment où vous donnerez votre code de livraison.',
            style: const TextStyle(fontSize: 12.5, color: _dark, height: 1.4),
          ),
        ),
      ]),
    );
  }

  Widget _carteCodeLivraison() {
    final code = _codes?['code_livraison'];
    return _carte(
      bord: _green.withValues(alpha: 0.35),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Row(children: [
          Icon(Icons.lock_rounded, color: _green),
          SizedBox(width: 10),
          Expanded(
            child: Text('Code de livraison',
                style: TextStyle(fontWeight: FontWeight.bold, color: _dark)),
          ),
        ]),
        const SizedBox(height: 4),
        const Text('À donner au livreur seulement quand il vous remet le colis',
            style: TextStyle(color: _grey, fontSize: 11.5)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: _green.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: code == null || code.isEmpty
                ? const SizedBox(
                    width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_codeVisible ? code : '● ● ● ● ● ● ●',
                    style: TextStyle(
                        fontSize: _codeVisible ? 30 : 22,
                        fontWeight: FontWeight.bold,
                        color: _green,
                        letterSpacing: _codeVisible ? 6 : 4)),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => setState(() => _codeVisible = !_codeVisible),
              icon: Icon(_codeVisible ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 16),
              label: Text(_codeVisible ? 'Masquer' : 'Afficher'),
              style: OutlinedButton.styleFrom(foregroundColor: _green, side: const BorderSide(color: _green)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: code == null || code.isEmpty
                  ? null
                  : () {
                      Clipboard.setData(ClipboardData(text: code));
                      setState(() => _codeCopie = true);
                      Future.delayed(const Duration(seconds: 2), () {
                        if (mounted) setState(() => _codeCopie = false);
                      });
                    },
              icon: Icon(_codeCopie ? Icons.check_rounded : Icons.copy_rounded, size: 16),
              label: Text(_codeCopie ? 'Copié !' : 'Copier'),
              style: ElevatedButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white),
            ),
          ),
        ]),
        if (_pourAutrePersonne && code != null && code.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Cette commande est pour ${_nomDestinataire ?? 'une autre personne'} : '
              'envoyez-lui ce code pour qu\'il le donne au livreur.',
              style: const TextStyle(color: _grey, fontSize: 11.5, height: 1.4)),
          const SizedBox(height: 8),
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () => _envoyerCodeDestinataire(code),
              icon: const Icon(Icons.send_rounded, size: 18, color: Colors.white),
              label: Text('Envoyer le code à ${_nomDestinataire ?? 'la personne'}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _bleu,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ]),
    );
  }

  // ── Commande pour une autre personne ────────────────────────────
  static String? _txt(dynamic v) {
    final t = v?.toString().trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  static String _chiffres(String? v) => (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');

  String? get _nomDestinataire => _txt(_c?['nom_destinataire']);
  String? get _telDestinataire => _txt(_c?['tel_destinataire']);

  /// Le destinataire n'est pas l'acheteur (autre numéro ou autre nom).
  bool get _pourAutrePersonne {
    final tel = _chiffres(_telDestinataire);
    if (tel.isEmpty) return false;
    final telAcheteur = _chiffres(_txt(_c?['acheteur_tel']));
    final nom = (_nomDestinataire ?? '').toLowerCase();
    final nomAcheteur = (_txt(_c?['acheteur_nom']) ?? '').toLowerCase();
    if (telAcheteur.isEmpty) return nom.isNotEmpty && nom != nomAcheteur;
    return !telAcheteur.endsWith(tel) && !tel.endsWith(telAcheteur);
  }

  String _messageCode(String code) {
    final prenom = (_nomDestinataire ?? '').split(' ').first;
    final numero = _txt(_c?['numero_commande']) ?? '';
    return 'Bonjour${prenom.isEmpty ? '' : ' $prenom'}, un colis GoDeliver'
        '${numero.isEmpty ? '' : ' (commande $numero)'} vous est envoyé depuis $_nomBoutique. '
        'Le livreur $_nomLivreur va vous l\'apporter. '
        'Donnez-lui ce code seulement quand il vous remet le colis : $code';
  }

  Future<void> _envoyerCodeDestinataire(String code) async {
    final message = _messageCode(code);
    var tel = _chiffres(_telDestinataire);
    if (tel.length == 8) tel = '226$tel'; // numéro burkinabè sans indicatif
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Envoyer le code à ${_nomDestinataire ?? 'la personne'}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _dark)),
            const SizedBox(height: 4),
            Text(_telDestinataire ?? '', style: const TextStyle(color: _grey)),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.chat_rounded, color: Color(0xFF25D366)),
              title: const Text('WhatsApp'),
              onTap: () {
                Navigator.pop(ctx);
                _ouvrir(Uri.parse('https://wa.me/$tel?text=${Uri.encodeComponent(message)}'));
              },
            ),
            ListTile(
              leading: const Icon(Icons.sms_rounded, color: _bleu),
              title: const Text('SMS'),
              onTap: () {
                Navigator.pop(ctx);
                _ouvrir(Uri.parse('sms:+$tel?body=${Uri.encodeComponent(message)}'));
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded, color: _grey),
              title: const Text('Copier le message'),
              onTap: () {
                Navigator.pop(ctx);
                Clipboard.setData(ClipboardData(text: message));
                _snack('Message copié : collez-le dans la conversation de votre choix.',
                    couleur: _green);
              },
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _ouvrir(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    _snack('Impossible d\'ouvrir l\'application. Utilisez « Copier le message ».');
  }

  Widget _carteDetails() {
    final c = _c!;
    Widget ligne(IconData i, String l, String v, {Color couleur = _grey}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, size: 16, color: couleur),
            const SizedBox(width: 10),
            SizedBox(width: 90, child: Text(l, style: const TextStyle(color: _grey, fontSize: 12))),
            Expanded(
              child: Text(v,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _dark)),
            ),
          ]),
        );
    final numero = c['numero_commande']?.toString();
    return _carte(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Détails de la commande',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _dark)),
        const SizedBox(height: 12),
        if (numero != null && numero.isNotEmpty) ligne(Icons.confirmation_number_rounded, 'N°', numero),
        ligne(Icons.storefront_rounded, 'Boutique', _nomBoutique, couleur: _bleu),
        if (c['nature_colis'] != null) ligne(Icons.inventory_2_outlined, 'Articles', c['nature_colis'].toString()),
        ligne(Icons.location_on_rounded, 'Livraison', c['adresse_arrivee']?.toString() ?? '—',
            couleur: _red),
        if (_nomDestinataire != null || _telDestinataire != null)
          ligne(Icons.person_pin_circle_rounded, 'Reçoit',
              [_nomDestinataire, _telDestinataire].whereType<String>().join(' · ')),
        if ((c['distance_km'] as num?) != null && (c['distance_km'] as num) > 0)
          ligne(Icons.route_rounded, 'Distance',
              '${(c['distance_km'] as num).toStringAsFixed(1)} km'),
        if (c['livreur_id'] != null) ligne(Icons.delivery_dining_rounded, 'Livreur', _nomLivreur),
        ligne(Icons.local_shipping_outlined, 'Frais', _prix(_frais)),
        ligne(Icons.payments_rounded, 'Total', _prix(_total), couleur: _green),
        ligne(Icons.verified_rounded, 'Paiement',
            _estPaye ? 'Payé — argent bloqué jusqu\'à la livraison' : 'Pas encore payé',
            couleur: _estPaye ? _green : _orange),
      ]),
    );
  }
}

/// Liste des livreurs validés et actifs, pour remplacer celui qui a refusé.
class _ChoixLivreurSheet extends StatefulWidget {
  final String? exclure;
  const _ChoixLivreurSheet({this.exclure});

  @override
  State<_ChoixLivreurSheet> createState() => _ChoixLivreurSheetState();
}

class _ChoixLivreurSheetState extends State<_ChoixLivreurSheet> {
  List<Map<String, dynamic>>? _livreurs;
  String _recherche = '';

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final list = await SupabaseService.fetchLivreursAvecCapacites();
      final ok = list.where((p) {
        final statut = p['statut_validation']?.toString();
        return p['id']?.toString() != widget.exclure &&
            (statut == null || statut == 'valide') &&
            p['is_active'] != false;
      }).toList();
      if (mounted) setState(() => _livreurs = ok);
    } catch (_) {
      if (mounted) setState(() => _livreurs = []);
    }
  }

  String _nom(Map<String, dynamic> p) {
    final n = '${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.trim();
    return n.isEmpty ? 'Livreur' : n;
  }

  @override
  Widget build(BuildContext context) {
    final filtres = (_livreurs ?? [])
        .where((p) =>
            _nom(p).toLowerCase().contains(_recherche) ||
            (p['city']?.toString().toLowerCase().contains(_recherche) ?? false))
        .toList();
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(children: [
          const SizedBox(height: 10),
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Choisir un autre livreur',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _dark)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _recherche = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Nom ou ville',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: _bg,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _livreurs == null
                ? const Center(child: CircularProgressIndicator())
                : filtres.isEmpty
                    ? const Center(
                        child: Text('Aucun livreur disponible pour le moment',
                            style: TextStyle(color: _grey)))
                    : ListView.separated(
                        controller: controller,
                        padding: const EdgeInsets.all(16),
                        itemCount: filtres.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final p = filtres[i];
                          final note = (p['note_moyenne'] as num?)?.toDouble();
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(color: Color(0xFFE5E7EB)),
                            ),
                            leading: CircleAvatar(
                              backgroundColor: _bleu.withValues(alpha: 0.1),
                              child: Text(_nom(p)[0].toUpperCase(),
                                  style: const TextStyle(color: _bleu, fontWeight: FontWeight.bold)),
                            ),
                            title: Text(_nom(p), style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text([
                              p['city']?.toString() ?? 'Ouagadougou',
                              if (note != null && note > 0) '⭐ ${note.toStringAsFixed(1)}',
                            ].join(' · ')),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => Navigator.pop(context, p),
                          );
                        },
                      ),
          ),
        ]),
      ),
    );
  }
}

// ── Dialog de notation ──────────────────────────────────────────────────────

class _DialogNotation extends StatefulWidget {
  final String nomLivreur;
  final String commandeId;
  final String livreurId;
  const _DialogNotation({
    required this.nomLivreur,
    required this.commandeId,
    required this.livreurId,
  });
  @override
  State<_DialogNotation> createState() => _DialogNotationState();
}

class _DialogNotationState extends State<_DialogNotation> {
  int _etoiles = 0;
  final _commentaireCtrl = TextEditingController();
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _commentaireCtrl.dispose();
    super.dispose();
  }

  String get _labelEtoiles {
    switch (_etoiles) {
      case 1: return 'Très mauvais 😞';
      case 2: return 'Mauvais 😕';
      case 3: return 'Correct 😐';
      case 4: return 'Bien 😊';
      case 5: return 'Excellent ! 🌟';
      default: return 'Appuyez sur une étoile';
    }
  }

  Future<void> _envoyer() async {
    if (_etoiles == 0) {
      setState(() => _erreur = 'Sélectionnez au moins une étoile.');
      return;
    }
    setState(() { _envoi = true; _erreur = null; });
    final err = await SupabaseService.noterLivreur(
      commandeId: widget.commandeId,
      livreurId: widget.livreurId,
      note: _etoiles.toDouble(),
      commentaire: _commentaireCtrl.text.trim(),
    );
    if (!mounted) return;
    if (err != null) {
      setState(() { _envoi = false; _erreur = err; });
    } else {
      Navigator.of(context).pop(_etoiles.toDouble());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Icône
          Container(
            width: 64, height: 64,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFFF59E0B), Color(0xFFEF4444)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.star_rounded, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 16),
          const Text('Évaluer le livreur',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 4),
          Text(widget.nomLivreur,
              style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280))),
          const SizedBox(height: 20),
          // Étoiles
          Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) {
            final filled = i < _etoiles;
            return GestureDetector(
              onTap: () => setState(() => _etoiles = i + 1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.all(4),
                child: Icon(
                  filled ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 40,
                  color: filled ? const Color(0xFFF59E0B) : const Color(0xFFD1D5DB),
                ),
              ),
            );
          })),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(_labelEtoiles,
                key: ValueKey(_etoiles),
                style: TextStyle(
                  fontSize: 13,
                  color: _etoiles > 0 ? const Color(0xFFF59E0B) : const Color(0xFF9CA3AF),
                  fontWeight: _etoiles > 0 ? FontWeight.w600 : FontWeight.normal,
                )),
          ),
          const SizedBox(height: 16),
          // Commentaire (optionnel)
          TextField(
            controller: _commentaireCtrl,
            maxLines: 3,
            maxLength: 200,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Commentaire (optionnel)…',
              hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
              filled: true,
              fillColor: const Color(0xFFF0F4FF),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
          if (_erreur != null) ...[
            const SizedBox(height: 4),
            Text(_erreur!, style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12)),
          ],
          const SizedBox(height: 12),
          // Boutons
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _envoi ? null : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Annuler'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: _envoi ? null : _envoyer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _envoi
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Envoyer', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
