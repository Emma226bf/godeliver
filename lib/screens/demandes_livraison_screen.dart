import 'package:flutter/material.dart';
import '../services/godeliver_state.dart';
import 'chekete/chat_screen.dart';

class DemandesLivraisonScreen extends StatefulWidget {
  const DemandesLivraisonScreen({super.key});

  @override
  State<DemandesLivraisonScreen> createState() =>
      _DemandesLivraisonScreenState();
}

class _DemandesLivraisonScreenState extends State<DemandesLivraisonScreen> {
  static const _blue     = Color(0xFF2196F3);
  static const _teal     = Color(0xFF00BFA5);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);
  static const _bgLight  = Color(0xFFF4F7FB);

  String _formatPrice(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    final mod = str.length % 3;
    for (int i = 0; i < str.length; i++) {
      if (i != 0 && (i - mod) % 3 == 0) buffer.write('\u202F');
      buffer.write(str[i]);
    }
    return '${buffer.toString()} FCFA';
  }

  @override
  void initState() {
    super.initState();
    goDeliverState.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    goDeliverState.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final demandes = goDeliverState.demandes;
    final enAttente = demandes
        .where((d) => d.statut == StatutDemande.enAttente)
        .toList();
    final autres = demandes
        .where((d) => d.statut != StatutDemande.enAttente)
        .toList();

    return Scaffold(
          backgroundColor: _bgLight,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: _textDark, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Demandes de livraison',
                    style: TextStyle(
                        color: _textDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                if (enAttente.isNotEmpty)
                  Text('${enAttente.length} en attente',
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFFF59E0B))),
              ],
            ),
          ),
          body: demandes.isEmpty
              ? _buildVide()
              : ListView(
                  padding: const EdgeInsets.all(16),
                  physics: const BouncingScrollPhysics(),
                  children: [
                    // ── Demandes en attente ─────────────────────────
                    if (enAttente.isNotEmpty) ...[
                      _sectionLabel('🔔 En attente de votre réponse'),
                      ...enAttente.map((d) => _buildCarteEnAttente(d)),
                      const SizedBox(height: 16),
                    ],
                    // ── Autres demandes ─────────────────────────────
                    if (autres.isNotEmpty) ...[
                      _sectionLabel('📋 Historique'),
                      ...autres.map((d) => _buildCarteHistorique(d)),
                    ],
                  ],
                ),
        );
  }

  // ─── Carte demande EN ATTENTE ─────────────────────────────────────────────
  Widget _buildCarteEnAttente(DemandeLivraison d) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFFF59E0B).withOpacity(0.1),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(children: [
              Container(
                width: 8, height: 8,
                decoration: const BoxDecoration(
                    color: Color(0xFFF59E0B), shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              const Text('Nouvelle demande',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF854F0B))),
              const Spacer(),
              Text(d.id,
                  style: const TextStyle(
                      fontSize: 11, color: Color(0xFF854F0B))),
            ]),
          ),
          // Corps
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Acheteur
                Row(children: [
                  const Icon(Icons.person_outline_rounded,
                      size: 16, color: _textGrey),
                  const SizedBox(width: 6),
                  Text(d.acheteurNom,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _textDark)),
                ]),
                const SizedBox(height: 8),
                // Articles
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: _bgLight,
                      borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Articles :',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: _textGrey)),
                      const SizedBox(height: 4),
                      ...d.articles.map((a) => Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Row(children: [
                              const Icon(Icons.circle,
                                  size: 5, color: _textGrey),
                              const SizedBox(width: 6),
                              Text(a,
                                  style: const TextStyle(
                                      fontSize: 12, color: _textDark)),
                            ]),
                          )),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // Montants
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Vos gains',
                              style: TextStyle(
                                  fontSize: 11, color: _textGrey)),
                          Text(_formatPrice(d.fraisLivraison),
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF16A34A))),
                        ]),
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Total commande',
                              style: TextStyle(
                                  fontSize: 11, color: _textGrey)),
                          Text(_formatPrice(d.montantTotal),
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: _textDark)),
                        ]),
                  ],
                ),
                const SizedBox(height: 14),
                // Boutons Accept / Refuse / Chat
                Row(children: [
                  // Chat
                  GestureDetector(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ChatScreen(
                                  nomInterlocuteur: d.acheteurNom,
                                  interlocuteurDisponible: true,
                                ))),
                    child: Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.chat_bubble_outline_rounded,
                          size: 18, color: _textGrey),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Refuser
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _confirmerRefus(d),
                      child: Container(
                        height: 42,
                        decoration: BoxDecoration(
                            border: Border.all(
                                color: const Color(0xFFDC2626)),
                            borderRadius: BorderRadius.circular(10)),
                        child: const Center(
                          child: Text('Refuser',
                              style: TextStyle(
                                  color: Color(0xFFDC2626),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Accepter
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: () {
                        goDeliverState.accepterDemande(d.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                'Demande ${d.id} acceptée ! 🛵'),
                            backgroundColor: const Color(0xFF16A34A),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        );
                      },
                      child: Container(
                        height: 42,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [_blue, _teal]),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(
                          child: Text('Accepter',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13)),
                        ),
                      ),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Carte historique ─────────────────────────────────────────────────────
  Widget _buildCarteHistorique(DemandeLivraison d) {
    final couleur = goDeliverState.statutCouleur(d.statut);
    final label   = goDeliverState.statutLabel(d.statut);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(children: [
        Container(
          width: 42, height: 42,
          decoration: BoxDecoration(
              color: couleur.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(Icons.delivery_dining_rounded,
              color: couleur, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(d.id,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _textDark)),
            Text(d.acheteurNom,
                style: const TextStyle(
                    fontSize: 11, color: _textGrey)),
          ],
        )),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: couleur.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8)),
            child: Text(label,
                style: TextStyle(
                    fontSize: 10,
                    color: couleur,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 3),
          Text(_formatPrice(d.fraisLivraison),
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _textDark)),
        ]),
      ]),
    );
  }

  // ─── Dialog refus ─────────────────────────────────────────────────────────
  void _confirmerRefus(DemandeLivraison d) {
    final msgCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Refuser la demande',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Vous pouvez laisser un message à l\'acheteur :',
              style: TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
          const SizedBox(height: 10),
          TextField(
            controller: msgCtrl,
            decoration: InputDecoration(
              hintText: 'Raison du refus (optionnel)',
              hintStyle:
                  const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                      color: Color(0xFF2196F3))),
            ),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              goDeliverState.refuserDemande(d.id,
                  message: msgCtrl.text.isNotEmpty
                      ? msgCtrl.text
                      : null);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Demande refusée.'),
                  backgroundColor: Color(0xFFDC2626),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626)),
            child: const Text('Confirmer',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: _textGrey)),
    );
  }

  Widget _buildVide() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delivery_dining_rounded,
              size: 64,
              color: const Color(0xFF6B7280).withOpacity(0.3)),
          const SizedBox(height: 16),
          const Text('Aucune demande pour le moment',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E))),
          const SizedBox(height: 6),
          const Text('Les demandes des acheteurs apparaîtront ici',
              style: TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
        ],
      ),
    );
  }
}
