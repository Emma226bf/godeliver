import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/supabase_service.dart';
import 'chat_screen.dart';
import 'livraison_screen.dart';
import 'accepter_livraison_screen.dart';
import 'refuser_livraison_screen.dart';
import '../page_livreur/suivi_livraison_screen.dart';

class DetailLivraisonScreen extends StatefulWidget {
  final Livraison livraison;

  const DetailLivraisonScreen({super.key, required this.livraison});

  @override
  State<DetailLivraisonScreen> createState() => _DetailLivraisonScreenState();
}

class _DetailLivraisonScreenState extends State<DetailLivraisonScreen> {
  String _statut = '';

  @override
  void initState() {
    super.initState();
    _statut = widget.livraison.statut;
  }

  Color get _couleurStatut {
    switch (_statut) {
      case 'en_attente':
        return Colors.orange;
      case 'en_cours':
        return const Color(0xFF2979FF);
      case 'termine':
      case 'livre':
        return const Color(0xFF43A047);
      default:
        return Colors.red;
    }
  }

  String get _labelStatut {
    switch (_statut) {
      case 'en_attente':
        return '⏳ En attente';
      case 'en_cours':
        return '🚴 En cours';
      case 'termine':
      case 'livre':
        return '✅ Terminé';
      case 'refuse':
        return '❌ Refusé';
      default:
        return '❌ Annulé';
    }
  }

  String get _labelUrgence {
    switch (widget.livraison.urgence) {
      case 'urgent':
        return '🔴 Urgent / Urgent';
      case 'normal':
        return '🟡 Normal / Normal';
      default:
        return '🟢 Pas pressé / Not urgent';
    }
  }

  Color get _couleurUrgence {
    switch (widget.livraison.urgence) {
      case 'urgent':
        return Colors.red;
      case 'normal':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  // ── Appel réel du client — corrigé, était vide (onPressed: () {}) ──
  Future<void> _appelerClient() async {
    final Uri uri = Uri(scheme: 'tel', path: widget.livraison.telephone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'effectuer l'appel")),
      );
    }
  }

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
        title: Text(
          'Livraison ${widget.livraison.numeroCommande.isNotEmpty ? widget.livraison.numeroCommande : widget.livraison.id}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12, top: 10, bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: _couleurStatut.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Text(
                _labelStatut,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Carte Client ──
            _buildSection(
              title: 'Client',
              icon: Icons.person_outline,
              child: Column(
                children: [
                  _buildInfoRow(
                    Icons.person,
                    'Nom',
                    widget.livraison.nomClient,
                  ),
                  const Divider(height: 20),
                  _buildInfoRow(
                    Icons.phone,
                    'Téléphone',
                    widget.livraison.telephone,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _appelerClient,
                          icon: const Icon(Icons.phone, size: 16),
                          label: const Text(
                            'Appeler',
                            style: TextStyle(fontSize: 12),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF43A047),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  nomInterlocuteur: widget.livraison.nomClient,
                                  interlocuteurDisponible: true,
                                  interlocuteurId: widget.livraison.acheteurId,
                                  roleInterlocuteur: 'Acheteur',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.chat_bubble_outline, size: 16),
                          label: const Text(
                            'Chat',
                            style: TextStyle(fontSize: 12),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2979FF),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Carte Trajet ──
            _buildSection(
              title: 'Trajet / Route',
              icon: Icons.route,
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF43A047),
                            ),
                            child: const Icon(
                              Icons.circle,
                              color: Colors.white,
                              size: 12,
                            ),
                          ),
                          Container(width: 2, height: 40, color: Colors.grey),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Départ / Departure',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.livraison.adresseDepart,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFE53935),
                        ),
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Arrivée / Destination',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.livraison.adresseArrivee,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.map_outlined,
                        color: Color(0xFF2979FF),
                      ),
                      label: const Text(
                        'Voir sur la carte / Open map',
                        style: TextStyle(
                          color: Color(0xFF2979FF),
                          fontSize: 13,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF2979FF)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Carte Colis ──
            _buildSection(
              title: 'Colis / Package',
              icon: Icons.inventory_2_outlined,
              child: Column(
                children: [
                  _buildInfoRow(
                    Icons.category_outlined,
                    'Nature / Type',
                    widget.livraison.natureColis,
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      const Icon(
                        Icons.flash_on_outlined,
                        size: 18,
                        color: Color(0xFF555555),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Urgence / Priority',
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _couleurUrgence.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _couleurUrgence.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          _labelUrgence,
                          style: TextStyle(
                            color: _couleurUrgence,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Carte Paiement ──
            _buildSection(
              title: 'Paiement / Payment',
              icon: Icons.payments_outlined,
              child: Column(
                children: [
                  _buildInfoRow(
                    Icons.account_balance_wallet_outlined,
                    'Montant / Amount',
                    '${widget.livraison.montant.toInt()} FCFA',
                  ),
                  const Divider(height: 20),
                  _buildInfoRow(
                    Icons.calendar_today_outlined,
                    'Date',
                    widget.livraison.date,
                  ),
                  const Divider(height: 20),
                  _buildInfoRow(
                    Icons.access_time,
                    'Heure / Time',
                    widget.livraison.heure,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Boutons action ──
            if (_statut == 'en_attente') ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final bool? result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RefuserLivraisonScreen(
                              livraison: widget.livraison,
                            ),
                          ),
                        );
                        if (result == true) {
                          try {
                            await SupabaseService.refuserCommande(
                                widget.livraison.id, message: 'Refusé par le livreur');
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text('Refus non enregistré : $e'),
                              backgroundColor: Colors.red));
                            return;
                          }
                          setState(() => _statut = 'refuse');
                          widget.livraison.statut = 'refuse';
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        foregroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '❌ Refuser / Decline',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        final bool? result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AccepterLivraisonScreen(
                              livraison: widget.livraison,
                            ),
                          ),
                        );
                        if (result == true) {
                          try {
                            await SupabaseService.accepterCommande(widget.livraison.id);
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text('Acceptation non enregistrée : $e'),
                              backgroundColor: Colors.red));
                            return;
                          }
                          setState(() => _statut = 'en_cours');
                          widget.livraison.statut = 'en_cours';
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF43A047),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '✅ Accepter / Accept',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (_statut == 'en_cours') ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  // Validation par le code du client, vérifiée par le serveur
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SuiviLivraisonScreen(livraisonId: widget.livraison.id),
                      ),
                    );
                    if (mounted) Navigator.pop(context);
                  },
                  icon: const Icon(
                    Icons.lock_open_outlined,
                    color: Colors.white,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2979FF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  label: const Text(
                    '🏁 Saisir le code client / Enter code',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ] else if (_statut == 'termine' || _statut == 'livre') ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF43A047).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF43A047).withValues(alpha: 0.3),
                  ),
                ),
                child: const Center(
                  child: Text(
                    '✅ Livraison terminée / Delivery completed',
                    style: TextStyle(
                      color: Color(0xFF43A047),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF2979FF), size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF555555)),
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
}
