import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../chat_screen.dart';
import 'confirmation_flow.dart';

class DetailSuiviLivraisonScreen extends StatefulWidget {
  final String codeConfirmation;
  final String? livraisonId;
  final String? nomLivreur;
  final String? telephoneLivreur; // ← ajouté pour le bouton Appeler

  const DetailSuiviLivraisonScreen({
    super.key,
    required this.codeConfirmation,
    this.livraisonId,
    this.nomLivreur,
    this.telephoneLivreur,
  });

  @override
  State<DetailSuiviLivraisonScreen> createState() =>
      _DetailSuiviLivraisonScreenState();
}

class _DetailSuiviLivraisonScreenState extends State<DetailSuiviLivraisonScreen>
    with SingleTickerProviderStateMixin {
  int _etapeActuelle = 1;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  // Code de confirmation passé par la livraison
  late final String _codeConfirmation;

  @override
  void initState() {
    super.initState();
    _codeConfirmation = widget.codeConfirmation;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // ── Appel du livreur ────────────────────────────────────────
  Future<void> _appelerLivreur() async {
    final String? telephone = widget.telephoneLivreur;

    if (telephone == null || telephone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Numéro du livreur non disponible"),
        ),
      );
      return;
    }

    final Uri uri = Uri(scheme: 'tel', path: telephone);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Impossible d'effectuer l'appel"),
        ),
      );
    }
  }

  final List<Map<String, dynamic>> _etapes = [
    {'label': 'Demande envoyée', 'icon': Icons.send_rounded, 'heure': '10:30'},
    {'label': 'Livreur assigné', 'icon': Icons.person_pin, 'heure': '10:35'},
    {
      'label': 'En cours de livraison',
      'icon': Icons.delivery_dining,
      'heure': '10:45',
    },
    {
      'label': 'Livraison terminée',
      'icon': Icons.check_circle_rounded,
      'heure': '--:--',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2979FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Suivi livraison',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => setState(() {}),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildStatutPrincipal(),
            const SizedBox(height: 16),
            _buildEtapes(),
            const SizedBox(height: 16),
            _buildInfoLivreur(),
            const SizedBox(height: 16),
            _buildDetailsCommande(),
            const SizedBox(height: 16),
            if (_etapeActuelle < 3)
              OutlinedButton.icon(
                onPressed: () => setState(() => _etapeActuelle++),
                icon: const Icon(Icons.skip_next),
                label: const Text('Simuler étape suivante (test)'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.grey,
                  side: const BorderSide(color: Colors.grey),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            if (_etapeActuelle == 3) ...[
              const SizedBox(height: 16),
              _buildNoterLivreur(),
            ],
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildStatutPrincipal() {
    final statuts = [
      {'label': '⏳ En attente', 'couleur': Colors.orange},
      {'label': '✅ Livreur assigné', 'couleur': const Color(0xFF2979FF)},
      {'label': '🚴 En cours', 'couleur': const Color(0xFF7C4DFF)},
      {'label': '🎉 Livré!', 'couleur': const Color(0xFF43A047)},
    ];

    final statut = statuts[_etapeActuelle];
    final Color couleur = statut['couleur'] as Color;
    final String label = statut['label'] as String;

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
          BoxShadow(
            color: couleur.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          ScaleTransition(
            scale: _etapeActuelle < 3
                ? _pulseAnim
                : const AlwaysStoppedAnimation(1.0),
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              child: Icon(
                _etapes[_etapeActuelle]['icon'] as IconData,
                color: Colors.white,
                size: 36,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'LIV001 • ${_etapes[_etapeActuelle]['heure']}',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          if (_etapeActuelle > 0 && _etapeActuelle < 3) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClientCodeScreen(code: _codeConfirmation),
                  ),
                );
              },
              icon: Icon(Icons.password_rounded, color: couleur),
              label: Text(
                'AFFICHER MON CODE',
                style: TextStyle(color: couleur, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEtapes() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.timeline, color: Color(0xFF2979FF), size: 18),
              SizedBox(width: 8),
              Text(
                'Étapes',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(_etapes.length, (i) {
            final bool fait = i <= _etapeActuelle;
            final bool actuel = i == _etapeActuelle;
            final Color couleur = fait
                ? const Color(0xFF2979FF)
                : Colors.grey.shade300;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: fait ? couleur : Colors.grey.shade200,
                        border: actuel
                            ? Border.all(color: couleur, width: 2)
                            : null,
                      ),
                      child: Icon(
                        _etapes[i]['icon'] as IconData,
                        color: fait ? Colors.white : Colors.grey,
                        size: 16,
                      ),
                    ),
                    if (i < _etapes.length - 1)
                      Container(
                        width: 2,
                        height: 36,
                        color: i < _etapeActuelle
                            ? couleur
                            : Colors.grey.shade200,
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (_etapes[i]['label'] as String).split('\n')[0],
                          style: TextStyle(
                            fontWeight: actuel
                                ? FontWeight.bold
                                : FontWeight.w500,
                            fontSize: 13,
                            color: fait ? const Color(0xFF1A1A2E) : Colors.grey,
                          ),
                        ),
                        Text(
                          (_etapes[i]['label'] as String).split('\n')[1],
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (i < _etapes.length - 1) const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _etapes[i]['heure'] as String,
                    style: TextStyle(
                      fontSize: 11,
                      color: fait ? const Color(0xFF2979FF) : Colors.grey,
                      fontWeight: fait ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInfoLivreur() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.person_outline, color: Color(0xFF2979FF), size: 18),
              SizedBox(width: 8),
              Text(
                'Votre livreur',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2979FF).withValues(alpha: 0.1),
                  border: Border.all(color: const Color(0xFF2979FF), width: 2),
                ),
                child: const Icon(
                  Icons.person,
                  color: Color(0xFF2979FF),
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.nomLivreur ?? 'Madi Konaté',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          i < 4 ? Icons.star_rounded : Icons.star_half_rounded,
                          color: Colors.amber,
                          size: 14,
                        ),
                      ),
                    ),
                    const Text(
                      '4.8 • 47 livraisons',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              // Boutons contact
              Column(
                children: [
                  // Bouton Appel — corrigé : lance l'appel réel
                  GestureDetector(
                    onTap: _appelerLivreur,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF43A047).withValues(alpha: 0.1),
                      ),
                      child: const Icon(
                        Icons.phone,
                        color: Color(0xFF43A047),
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Bouton Chat
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          nomInterlocuteur: widget.nomLivreur ?? 'Madi Konaté',
                          interlocuteurDisponible: true,
                        ),
                      ),
                    ),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF2979FF).withValues(alpha: 0.1),
                      ),
                      child: const Icon(
                        Icons.chat_bubble_outline,
                        color: Color(0xFF2979FF),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCommande() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                color: Color(0xFF2979FF),
                size: 18,
              ),
              SizedBox(width: 8),
              Text(
                'Détails commande',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildInfoRow(
            Icons.circle,
            'Départ',
            'Secteur 15, Ouagadougou',
            const Color(0xFF43A047),
          ),
          const Divider(height: 16),
          _buildInfoRow(
            Icons.location_on,
            'Arrivée',
            'SIAO, Ouagadougou',
            const Color(0xFFE53935),
          ),
          const Divider(height: 16),
          _buildInfoRow(
            Icons.inventory_2_outlined,
            'Colis',
            'Documents administratifs',
            const Color(0xFF2979FF),
          ),
          const Divider(height: 16),
          _buildInfoRow(
            Icons.flash_on_outlined,
            'Urgence',
            'Urgent',
            Colors.red,
          ),
          const Divider(height: 16),
          _buildInfoRow(
            Icons.payments_outlined,
            'Montant',
            '2500 FCFA',
            const Color(0xFF2979FF),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
    Color couleur,
  ) {
    return Row(
      children: [
        Icon(icon, size: 16, color: couleur),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1A2E),
          ),
        ),
      ],
    );
  }

  Widget _buildNoterLivreur() {
    int _note = 0;
    return StatefulBuilder(
      builder: (context, setLocalState) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              const Text(
                'Livraison terminée !',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Color(0xFF43A047),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Notez votre livreur',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => GestureDetector(
                    onTap: () => setLocalState(() => _note = i + 1),
                    child: Icon(
                      i < _note
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: Colors.amber,
                      size: 36,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_note > 0)
                ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Note envoyée, merci !'),
                        backgroundColor: Color(0xFF43A047),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2979FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 12,
                    ),
                  ),
                  child: const Text('Envoyer la note'),
                ),
            ],
          ),
        );
      },
    );
  }
}
