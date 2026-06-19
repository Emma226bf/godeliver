import 'package:flutter/material.dart';

const _blue = Color(0xFF1A56DB);
const _teal = Color(0xFF00BFA5);
const _dark = Color(0xFF0F172A);
const _grey = Color(0xFF64748B);
const _bg = Color(0xFFF0F4FF);
const _white = Colors.white;
const _green = Color(0xFF16A34A);
const _orange = Color(0xFFF59E0B);
const _red = Color(0xFFDC2626);

class CommandeAcheteur {
  final String id,
      nomProduit,
      boutique,
      livreurNom,
      adresseLivraison,
      heure,
      date;
  final int montantTotal, fraisLivraison;
  String statut;
  CommandeAcheteur({
    required this.id,
    required this.nomProduit,
    required this.boutique,
    required this.montantTotal,
    required this.fraisLivraison,
    required this.livreurNom,
    required this.adresseLivraison,
    required this.heure,
    required this.date,
    required this.statut,
  });
}

final List<CommandeAcheteur> commandesAcheteurDemo = [
  CommandeAcheteur(
    id: 'GD-20260521-0001',
    nomProduit: 'Bazin richesse doré',
    boutique: 'Mode Burkina',
    montantTotal: 45500,
    fraisLivraison: 500,
    livreurNom: 'Madi Konaté',
    adresseLivraison: 'Secteur 15, Ouagadougou',
    heure: '14:32',
    date: '21/05/2026',
    statut: 'en_attente',
  ),
  CommandeAcheteur(
    id: 'GD-20260520-0047',
    nomProduit: 'Pagne Wax Vlisco',
    boutique: 'Wax Palace',
    montantTotal: 9000,
    fraisLivraison: 500,
    livreurNom: 'Adama Sawadogo',
    adresseLivraison:
        'Patte d'
        'Oie, Ouagadougou',
    heure: '10:15',
    date: '20/05/2026',
    statut: 'livre',
  ),
  CommandeAcheteur(
    id: 'GD-20260519-0023',
    nomProduit: 'Boubou cérémonie',
    boutique: 'Mode Burkina',
    montantTotal: 38500,
    fraisLivraison: 500,
    livreurNom: 'Issouf Compaoré',
    adresseLivraison: 'Gounghin, Ouagadougou',
    heure: '16:45',
    date: '19/05/2026',
    statut: 'en_cours',
  ),
];

class CommandesAcheteurScreen extends StatefulWidget {
  const CommandesAcheteurScreen({super.key});
  @override
  State<CommandesAcheteurScreen> createState() => _State();
}

class _State extends State<CommandesAcheteurScreen> {
  String _filtre = 'Tout';
  final _filtres = ['Tout', 'En attente', 'En cours', 'Livré', 'Annulé'];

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

  List<CommandeAcheteur> get _filtered {
    if (_filtre == 'Tout') return commandesAcheteurDemo;
    final map = {
      'En attente': 'en_attente',
      'En cours': 'en_cours',
      'Livré': 'livre',
      'Annulé': 'annule',
    };
    return commandesAcheteurDemo
        .where((c) => c.statut == map[_filtre])
        .toList();
  }

  Color _sc(String s) {
    switch (s) {
      case 'en_attente':
        return _orange;
      case 'en_cours':
        return _blue;
      case 'livre':
        return _green;
      default:
        return _red;
    }
  }

  String _sl(String s) {
    switch (s) {
      case 'en_attente':
        return 'En attente';
      case 'en_cours':
        return 'En cours';
      case 'livre':
        return 'Livré';
      default:
        return 'Annulé';
    }
  }

  @override
  Widget build(BuildContext context) {
    final enAttente = commandesAcheteurDemo
        .where((c) => c.statut == 'en_attente')
        .length;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _white,
        elevation: 0,
        surfaceTintColor: _white,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.arrow_back_rounded, color: _dark),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Mes commandes',
              style: TextStyle(
                color: _dark,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
            if (enAttente > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _red,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$enAttente',
                  style: const TextStyle(
                    color: _white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            color: _white,
            height: 48,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _filtres.length,
              itemBuilder: (_, i) {
                final f = _filtres[i];
                final sel = f == _filtre;
                return GestureDetector(
                  onTap: () => setState(() => _filtre = f),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: sel ? _blue : _bg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: sel ? _blue : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        f,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: sel ? FontWeight.bold : FontWeight.w500,
                          color: sel ? _white : _grey,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: _filtered.isEmpty
                ? Center(
                    child: Text(
                      'Aucune commande',
                      style: TextStyle(color: _grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) => _card(_filtered[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _card(CommandeAcheteur c) {
    final col = _sc(c.statut);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _blue.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            decoration: BoxDecoration(
              color: col.withValues(alpha: 0.06),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: col.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.receipt_rounded, color: col, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.id,
                        style: TextStyle(
                          fontSize: 11,
                          color: _grey.withValues(alpha: 0.8),
                        ),
                      ),
                      Text(
                        _sl(c.statut),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: col,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${c.heure}  ${c.date}',
                  style: TextStyle(
                    fontSize: 10,
                    color: _grey.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.nomProduit,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _dark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  c.boutique,
                  style: TextStyle(
                    fontSize: 12,
                    color: _grey.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.delivery_dining_rounded,
                      size: 14,
                      color: _teal,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      c.livreurNom,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _dark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 12,
                      color: _grey,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        c.adresseLivraison,
                        style: TextStyle(
                          fontSize: 11,
                          color: _grey.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total payé',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _dark,
                      ),
                    ),
                    Text(
                      _fmt(c.montantTotal),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: _blue,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
