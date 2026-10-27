import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../chat_screen.dart';
import '../../services/supabase_service.dart';
import 'confirmation_flow.dart';

/// Suivi d'une commande côté ACHETEUR, à partir des vraies données Supabase.
///
/// Remplace l'ancienne maquette (livreur « Madi Konaté », adresses, montant et
/// code « 0000 » écrits en dur, bouton « Simuler étape suivante »).
/// Le code de livraison n'est jamais passé en paramètre : il est lu à la
/// demande, uniquement par l'acheteur.
class DetailSuiviLivraisonScreen extends StatefulWidget {
  final String livraisonId;

  const DetailSuiviLivraisonScreen({super.key, required this.livraisonId});

  @override
  State<DetailSuiviLivraisonScreen> createState() =>
      _DetailSuiviLivraisonScreenState();
}

class _DetailSuiviLivraisonScreenState extends State<DetailSuiviLivraisonScreen>
    with SingleTickerProviderStateMixin {
  static const _blue = Color(0xFF2979FF);
  static const _violet = Color(0xFF7C4DFF);
  static const _green = Color(0xFF43A047);
  static const _purple = Color(0xFF7C3AED);
  static const _dark = Color(0xFF1A1A2E);

  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  StreamSubscription? _sub;
  Map<String, dynamic>? _row;
  bool _chargement = true;
  String? _erreur;

  Map<String, dynamic>? _livreur;
  String? _livreurCharge; // id du livreur dont le profil est chargé
  bool _ouvertureCode = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _abonner();
  }

  void _abonner() {
    _sub?.cancel();
    _sub = SupabaseService.streamMesCommandesAcheteur().listen((rows) {
      final match = rows.firstWhere(
        (r) => r['id'].toString() == widget.livraisonId,
        orElse: () => <String, dynamic>{},
      );
      if (!mounted) return;
      setState(() {
        _row = match.isEmpty ? null : match;
        _chargement = false;
        _erreur = match.isEmpty ? 'Commande introuvable.' : null;
      });
      _chargerLivreur();
    }, onError: (e) {
      if (!mounted) return;
      setState(() {
        _chargement = false;
        _erreur = 'Impossible de charger la commande.';
      });
    });
  }

  Future<void> _chargerLivreur() async {
    final id = _row?['livreur_id']?.toString();
    if (id == null || id.isEmpty || id == _livreurCharge) return;
    _livreurCharge = id;
    try {
      final p = await SupabaseService.client
          .from('profiles')
          .select('*')
          .eq('id', id)
          .maybeSingle();
      if (mounted && p != null) setState(() => _livreur = p);
    } catch (e) {
      debugPrint('Profil livreur : $e');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  // ── État dérivé ───────────────────────────────────────────────
  String get _statut => _row?['statut']?.toString() ?? 'en_attente';
  bool get _estService => _row?['paiement_statut'] != null;
  bool get _estPaye => !_estService || _row?['paiement_statut'] == 'paye';
  bool get _livreurAssigne =>
      (_row?['livreur_id']?.toString() ?? '').isNotEmpty &&
      _statut != 'en_attente' && _statut != 'refuse';
  bool get _estTermine => _statut == 'termine' || _statut == 'livre';
  bool get _estAnnule => _statut == 'annule' || _statut == 'refuse';
  bool get _collecteFaite => _row?['code_collecte_verifie'] == true;
  bool get _estRetrait => _statut == 'retrait_boutique';

  /// 0 = commande envoyée, 1 = livreur assigné, 2 = en route, 3 = livrée
  int get _etape {
    if (_estTermine) return 3;
    if (!_livreurAssigne) return 0;
    // Demande de service : « en route » seulement une fois le colis récupéré.
    // Marketplace : pas d'étape de collecte, en_cours = en route.
    if (_estService) return _collecteFaite ? 2 : 1;
    return _statut == 'en_cours' ? 2 : 1;
  }

  String get _numero {
    final n = _row?['numero_commande']?.toString();
    if (n != null && n.isNotEmpty) return n;
    final id = widget.livraisonId;
    return 'GD-${(id.length > 8 ? id.substring(0, 8) : id).toUpperCase()}';
  }

  String _heure(String colonne) {
    final dt = DateTime.tryParse(_row?[colonne]?.toString() ?? '')?.toLocal();
    if (dt == null) return '--:--';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String get _nomLivreur {
    final p = _livreur;
    if (p == null) return 'Livreur';
    final nom = '${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.trim();
    return nom.isNotEmpty ? nom : 'Livreur';
  }

  String? get _telLivreur {
    final t = _livreur?['phone']?.toString() ?? _livreur?['telephone']?.toString();
    return (t == null || t.isEmpty) ? null : t;
  }

  // ── Actions ───────────────────────────────────────────────────
  Future<void> _appelerLivreur() async {
    final tel = _telLivreur;
    if (tel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Numéro du livreur non disponible')),
      );
      return;
    }
    final uri = Uri(scheme: 'tel', path: tel);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'effectuer l'appel")),
      );
    }
  }

  /// Lit le code de livraison au moment où l'acheteur veut l'afficher.
  /// Demande de service : table protégée livraison_codes (acheteur seul).
  /// Commande marketplace : colonne code_confirmation de la livraison.
  Future<void> _afficherCode({bool collecte = false}) async {
    if (_ouvertureCode) return;
    setState(() => _ouvertureCode = true);
    // Codes générés et lus par le serveur (acheteur uniquement) :
    // marketplace → créés à la commande ; demande de service → après paiement.
    String? code;
    try {
      final codes = await SupabaseService.codesCommande(widget.livraisonId);
      code = collecte ? codes['code_collecte'] : codes['code_livraison'];
    } catch (e) {
      debugPrint('Lecture du code : $e');
    }
    if (!mounted) return;
    setState(() => _ouvertureCode = false);
    if (code == null || code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Code pas encore disponible pour cette commande.'),
      ));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ClientCodeScreen(code: code!)),
    );
  }

  // ── UI ────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: _blue,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Suivi livraison',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _row == null
              ? _buildErreur()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildStatutPrincipal(),
                      const SizedBox(height: 16),
                      if (!_estAnnule && !_estRetrait) ...[
                        _buildEtapes(),
                        const SizedBox(height: 16),
                      ],
                      if (_livreurAssigne) ...[
                        _buildInfoLivreur(),
                        const SizedBox(height: 16),
                      ],
                      _buildDetailsCommande(),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
    );
  }

  Widget _buildErreur() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.error_outline_rounded, size: 56, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(_erreur ?? 'Commande introuvable.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: Colors.grey)),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              setState(() => _chargement = true);
              _abonner();
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ]),
      ),
    );
  }

  Widget _buildStatutPrincipal() {
    final String label;
    final Color couleur;
    final IconData icone;
    if (_estAnnule) {
      label = _statut == 'refuse' ? '❌ Refusée' : '❌ Annulée';
      couleur = Colors.red;
      icone = Icons.cancel_rounded;
    } else if (_estRetrait) {
      label = '🏪 À retirer en boutique';
      couleur = const Color(0xFF00897B);
      icone = Icons.store_rounded;
    } else if (_estService && _livreurAssigne && !_estPaye) {
      label = '💳 Paiement requis';
      couleur = Colors.orange;
      icone = Icons.payment_rounded;
    } else {
      const libelles = ['⏳ En attente', '✅ Livreur assigné', '🚴 En route', '🎉 Livrée !'];
      const couleurs = [Colors.orange, _blue, _violet, _green];
      const icones = [Icons.send_rounded, Icons.person_pin, Icons.delivery_dining, Icons.check_circle_rounded];
      label = libelles[_etape];
      couleur = couleurs[_etape];
      icone = icones[_etape];
    }

    // Code visible une fois le livreur assigné (et la demande payée), jusqu'à la remise
    final peutVoirCode = _livreurAssigne && _estPaye && !_estTermine && !_estAnnule;
    final enCours = !_estTermine && !_estAnnule && !_estRetrait;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [couleur, couleur.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: couleur.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          ScaleTransition(
            scale: enCours ? _pulseAnim : const AlwaysStoppedAnimation(1.0),
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              child: Icon(icone, color: Colors.white, size: 36),
            ),
          ),
          const SizedBox(height: 12),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18, height: 1.4)),
          const SizedBox(height: 8),
          Text(_numero, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          if (_estAnnule && (_row?['note_refus']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(_row!['note_refus'].toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 12)),
          ],
          if (_estService && _livreurAssigne && !_estPaye && !_estAnnule) ...[
            const SizedBox(height: 10),
            const Text(
              'Payez depuis le suivi de votre demande pour que le livreur se mette en route.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
          if (_estRetrait) ...[
            const SizedBox(height: 10),
            const Text('Présentez votre code de retrait à la caisse de la boutique.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 12)),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _ouvertureCode ? null : () => _afficherCode(collecte: true),
              icon: Icon(Icons.password_rounded, color: couleur),
              label: Text('AFFICHER MON CODE DE RETRAIT',
                  style: TextStyle(color: couleur, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
          if (peutVoirCode) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _ouvertureCode ? null : () => _afficherCode(),
              icon: Icon(Icons.password_rounded, color: couleur),
              label: Text('AFFICHER MON CODE',
                  style: TextStyle(color: couleur, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            if (_estService && !_collecteFaite) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _ouvertureCode ? null : () => _afficherCode(collecte: true),
                icon: const Icon(Icons.store_rounded, color: Colors.white, size: 18),
                label: const Text('Code de collecte (pour l\'expéditeur)',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildEtapes() {
    final etapes = [
      {'label': 'Commande envoyée', 'icon': Icons.send_rounded, 'heure': _heure('created_at')},
      {'label': 'Livreur assigné', 'icon': Icons.person_pin, 'heure': _etape >= 1 ? _heure('date_acceptation') : '--:--'},
      {
        'label': _estService ? 'Colis récupéré — en route' : 'En cours de livraison',
        'icon': Icons.delivery_dining,
        'heure': _etape >= 2 ? _heure('date_collecte') : '--:--',
      },
      {'label': 'Livraison terminée', 'icon': Icons.check_circle_rounded, 'heure': _etape >= 3 ? _heure('date_livraison') : '--:--'},
    ];

    return _carte(
      titre: 'Étapes',
      icone: Icons.timeline,
      child: Column(
        children: List.generate(etapes.length, (i) {
          final fait = i <= _etape;
          final actuel = i == _etape;
          final couleur = fait ? _blue : Colors.grey.shade300;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fait ? couleur : Colors.grey.shade200,
                    border: actuel ? Border.all(color: couleur, width: 2) : null,
                  ),
                  child: Icon(etapes[i]['icon'] as IconData,
                      color: fait ? Colors.white : Colors.grey, size: 16),
                ),
                if (i < etapes.length - 1)
                  Container(width: 2, height: 36,
                      color: i < _etape ? couleur : Colors.grey.shade200),
              ]),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    etapes[i]['label'] as String,
                    style: TextStyle(
                      fontWeight: actuel ? FontWeight.bold : FontWeight.w500,
                      fontSize: 13,
                      color: fait ? _dark : Colors.grey,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  etapes[i]['heure'] as String,
                  style: TextStyle(
                    fontSize: 11,
                    color: fait ? _blue : Colors.grey,
                    fontWeight: fait ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildInfoLivreur() {
    final note = (_livreur?['note_moyenne'] as num?)?.toDouble();
    final missions = (_livreur?['total_missions'] as num?)?.toInt();
    final livreurId = _row?['livreur_id']?.toString();

    return _carte(
      titre: 'Votre livreur',
      icone: Icons.person_outline,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _blue.withValues(alpha: 0.1),
              border: Border.all(color: _blue, width: 2),
            ),
            child: Center(
              child: Text(
                _nomLivreur.isNotEmpty ? _nomLivreur[0].toUpperCase() : '?',
                style: const TextStyle(color: _blue, fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_nomLivreur,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _dark)),
                const SizedBox(height: 3),
                if (note != null && note > 0)
                  Row(children: [
                    const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                    Text(' ${note.toStringAsFixed(1)}${missions != null ? ' • $missions livraisons' : ''}',
                        style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ])
                else
                  const Text('Nouveau livreur', style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          Column(
            children: [
              _boutonRond(Icons.phone, _green, _appelerLivreur),
              const SizedBox(height: 8),
              _boutonRond(Icons.chat_bubble_outline, _blue, () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      nomInterlocuteur: _nomLivreur,
                      interlocuteurDisponible: true,
                      interlocuteurId: livreurId,
                      roleInterlocuteur: 'Livreur',
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _boutonRond(IconData icone, Color couleur, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(shape: BoxShape.circle, color: couleur.withValues(alpha: 0.1)),
        child: Icon(icone, color: couleur, size: 20),
      ),
    );
  }

  Widget _buildDetailsCommande() {
    final depart = (_row?['adresse_collecte'] ?? _row?['adresse_depart'])?.toString();
    final arrivee = (_row?['adresse_arrivee'] ?? _row?['adresse_livraison'] ?? _row?['adresse'])?.toString();
    final montant = _row?['montant_total'] ?? _row?['montant'];

    String colis = _row?['nature_colis']?.toString() ?? '';
    final articles = _row?['articles'];
    if (articles is List && articles.isNotEmpty) {
      colis = articles.map((a) {
        if (a is Map) {
          final qte = a['quantity'] ?? a['quantite'] ?? 1;
          return '${qte}x ${a['name'] ?? a['nom'] ?? 'Article'}';
        }
        return a.toString();
      }).join(', ');
    }

    final lignes = <Widget>[
      if ((_row?['nom_boutique']?.toString() ?? '').isNotEmpty)
        _ligne(Icons.storefront_rounded, 'Boutique', _row!['nom_boutique'].toString(), _blue),
      if ((depart ?? '').isNotEmpty)
        _ligne(Icons.circle, _estService ? 'Collecte' : 'Départ', depart!, _green),
      if ((arrivee ?? '').isNotEmpty)
        _ligne(Icons.location_on, 'Arrivée', arrivee!, const Color(0xFFE53935)),
      if (colis.isNotEmpty)
        _ligne(Icons.inventory_2_outlined, 'Colis', colis, _purple),
      if (montant != null)
        _ligne(Icons.payments_outlined, 'Montant', '$montant FCFA', _blue),
    ];

    return _carte(
      titre: 'Détails commande',
      icone: Icons.receipt_long_outlined,
      child: Column(
        children: [
          for (var i = 0; i < lignes.length; i++) ...[
            if (i > 0) const Divider(height: 16),
            lignes[i],
          ],
        ],
      ),
    );
  }

  Widget _ligne(IconData icon, String label, String value, Color couleur) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: couleur),
        const SizedBox(width: 10),
        SizedBox(width: 80, child: Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey))),
        Expanded(
          child: Text(value,
              textAlign: TextAlign.right,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _dark)),
        ),
      ],
    );
  }

  Widget _carte({required String titre, required IconData icone, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icone, color: _blue, size: 18),
            const SizedBox(width: 8),
            Text(titre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _dark)),
          ]),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
