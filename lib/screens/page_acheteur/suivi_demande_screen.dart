import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/demande_service.dart';
import 'paiement_service_screen.dart';

/// Écran de suivi d'une demande de service après soumission.
/// Affiche l'animation d'attente, gère le refus de l'acteur,
/// et déclenche le paiement quand l'acteur accepte.
class SuiviDemandeScreen extends StatefulWidget {
  final DemandeService demande;
  final String nomActeur;
  final String? avatarActeur;
  final double noteActeur;

  const SuiviDemandeScreen({
    super.key,
    required this.demande,
    required this.nomActeur,
    this.avatarActeur,
    this.noteActeur = 4.5,
  });

  @override
  State<SuiviDemandeScreen> createState() => _SuiviDemandeScreenState();
}

class _SuiviDemandeScreenState extends State<SuiviDemandeScreen>
    with TickerProviderStateMixin {

  // ── Statut ────────────────────────────────────────────────────
  // 'attente' | 'accepte' | 'refuse'
  String _statut = 'attente';
  String? _motifRefus;

  // ── Animation ─────────────────────────────────────────────────
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  late AnimationController _rotateCtrl;

  // ── Timer simulation (à remplacer par Supabase Realtime) ──────
  Timer? _simulTimer;
  int _secondesAttente = 0;

  // ── Motifs de refus prédéfinis ─────────────────────────────────
  static const List<String> _motifsRefus = [
    'Je suis trop loin du lieu de départ',
    'Je ne suis plus disponible',
    'Colis trop lourd / volumineux',
    'Destination hors de ma zone',
    'Problème avec mon véhicule',
    'Autre raison',
  ];
  String? _motifSelectionne;
  final _autreMotifCtrl = TextEditingController();
  bool _showMotifs = false;

  Color get _couleurType {
    switch (widget.demande.typeService) {
      case TypeService.livraisonColis: return const Color(0xFF1A56DB);
      case TypeService.envoiColis:     return const Color(0xFF7C3AED);
      case TypeService.chauffeur:      return const Color(0xFF00897B);
      case TypeService.coursierPied:   return const Color(0xFFF59E0B);
    }
  }

  IconData get _iconeType {
    switch (widget.demande.typeService) {
      case TypeService.livraisonColis: return Icons.shopping_bag_rounded;
      case TypeService.envoiColis:     return Icons.send_rounded;
      case TypeService.chauffeur:      return Icons.drive_eta_rounded;
      case TypeService.coursierPied:   return Icons.directions_walk_rounded;
    }
  }

  @override
  void initState() {
    super.initState();

    // Animation pulse
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    // Animation rotation
    _rotateCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 3))
      ..repeat();

    // Simulation : après 5 secondes, l'acteur "accepte"
    // En production : remplacer par Supabase Realtime channel
    _simulTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() => _secondesAttente++);
      // Simulation : acceptation après 5s
      if (_secondesAttente >= 5 && _statut == 'attente') {
        t.cancel();
        _onActeurAccepte();
      }
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _rotateCtrl.dispose();
    _simulTimer?.cancel();
    _autreMotifCtrl.dispose();
    super.dispose();
  }

  void _onActeurAccepte() {
    if (!mounted) return;
    setState(() => _statut = 'accepte');
    // Attendre 1.5s puis naviguer vers paiement
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(
        builder: (_) => PaiementServiceScreen(
          demande: widget.demande,
          nomActeur: widget.nomActeur,
          noteActeur: widget.noteActeur,
          couleurType: _couleurType,
        ),
      ));
    });
  }

  void _simulerRefus() {
    // Pour la démo — en prod c'est déclenché par Supabase Realtime
    _simulTimer?.cancel();
    setState(() => _statut = 'refuse');
  }

  void _choisirAutreActeur() {
    Navigator.pop(context); // Retour à la carte acteurs
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        backgroundColor: _couleurType,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          _statut == 'attente' ? 'Demande en cours...'
              : _statut == 'accepte' ? 'Acceptée !'
              : 'Demande déclinée',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _statut == 'attente' ? _buildAttente()
          : _statut == 'accepte' ? _buildAccepte()
          : _buildRefus(),
    );
  }

  // ── Écran attente ─────────────────────────────────────────────
  Widget _buildAttente() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          // Animation pulse
          ScaleTransition(
            scale: _pulseAnim,
            child: Container(
              width: 140, height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _couleurType.withOpacity(0.1),
                border: Border.all(color: _couleurType.withOpacity(0.3), width: 2)),
              child: Center(
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: _couleurType.withOpacity(0.15),
                  child: Icon(_iconeType, color: _couleurType, size: 48)),
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'En attente de ${widget.nomActeur}',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _couleurType),
            textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(
            'Votre demande a été envoyée. L\'acteur doit accepter ou décliner dans les 2 minutes.',
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.5),
            textAlign: TextAlign.center),
          const SizedBox(height: 32),

          // Info acteur
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
            child: Row(children: [
              CircleAvatar(radius: 28, backgroundColor: _couleurType.withOpacity(0.1),
                  child: Icon(_iconeType, color: _couleurType, size: 28)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.nomActeur,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Row(children: [
                  const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 14),
                  Text(' ${widget.noteActeur}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ]),
              ])),
              // Indicateur temps
              Column(children: [
                AnimatedBuilder(
                  animation: _rotateCtrl,
                  builder: (_, child) => Transform.rotate(
                    angle: _rotateCtrl.value * 2 * 3.14159,
                    child: child),
                  child: Icon(Icons.sync_rounded, color: _couleurType, size: 22)),
                const SizedBox(height: 4),
                Text('${_secondesAttente}s', style: TextStyle(color: _couleurType, fontSize: 11)),
              ]),
            ]),
          ),

          const SizedBox(height: 24),

          // Bouton annuler
          TextButton(
            onPressed: () {
              _simulTimer?.cancel();
              Navigator.pop(context);
            },
            child: Text('Annuler la demande',
                style: TextStyle(color: Colors.red.shade400, fontWeight: FontWeight.w600))),

          // Bouton simulation refus (pour démo uniquement)
          const SizedBox(height: 8),
          TextButton(
            onPressed: _simulerRefus,
            child: const Text('[ Simuler un refus ]',
                style: TextStyle(color: Colors.grey, fontSize: 11))),
        ]),
      ),
    );
  }

  // ── Écran accepté ─────────────────────────────────────────────
  Widget _buildAccepte() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF16A34A).withOpacity(0.1)),
            child: const Icon(Icons.check_circle_rounded,
                color: Color(0xFF16A34A), size: 64)),
          const SizedBox(height: 24),
          Text('${widget.nomActeur} a accepté !',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold,
                  color: Color(0xFF16A34A))),
          const SizedBox(height: 12),
          const Text('Redirection vers le paiement...',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          const SizedBox(height: 24),
          CircularProgressIndicator(color: _couleurType),
        ]),
      ),
    );
  }

  // ── Écran refus ───────────────────────────────────────────────
  Widget _buildRefus() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const SizedBox(height: 20),
        Container(
          width: 90, height: 90,
          decoration: BoxDecoration(shape: BoxShape.circle,
              color: Colors.red.withOpacity(0.1)),
          child: const Icon(Icons.cancel_rounded, color: Colors.red, size: 56)),
        const SizedBox(height: 20),
        Text('${widget.nomActeur} a décliné votre offre',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
                color: Colors.red),
            textAlign: TextAlign.center),
        const SizedBox(height: 8),
        if (_motifRefus != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(color: Colors.red.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              const Icon(Icons.info_outline_rounded, color: Colors.red, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text('Motif : $_motifRefus',
                  style: const TextStyle(color: Colors.red, fontSize: 13))),
            ])),
        const SizedBox(height: 32),

        // Options
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
          child: Column(children: [
            const Text('Que voulez-vous faire ?',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _choisirAutreActeur,
                icon: const Icon(Icons.person_search_rounded, color: Colors.white),
                label: const Text('Choisir un autre acteur',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                    backgroundColor: _couleurType,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14)))),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                icon: const Icon(Icons.home_rounded, color: Colors.red),
                label: const Text('Annuler la demande',
                    style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14)))),
          ]),
        ),
      ]),
    );
  }
}
