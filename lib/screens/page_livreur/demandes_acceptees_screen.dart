import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../chekete/livraison_screen.dart';

/// Écran affichant les demandes de livraison que le livreur a déjà acceptées.
/// Chaque carte possède un bouton "À démarrer" qui démarre la course et
/// redirige vers l'onglet "En cours" de LivraisonScreen.
class DemandesAccepteesScreen extends StatefulWidget {
  const DemandesAccepteesScreen({super.key});

  @override
  State<DemandesAccepteesScreen> createState() =>
      _DemandesAccepteesScreenState();
}

class _DemandesAccepteesScreenState extends State<DemandesAccepteesScreen> {
  List<Map<String, dynamic>> _demandesAcceptees = [];
  bool _isLoading = true;
  final Set<String> _demarrantIds = {};

  @override
  void initState() {
    super.initState();
    _chargerDemandesAcceptees();
  }

  Future<void> _chargerDemandesAcceptees() async {
    setState(() => _isLoading = true);
    try {
      final userId = SupabaseService.client.auth.currentUser?.id;
      if (userId == null) {
        setState(() => _isLoading = false);
        return;
      }
      final response = await SupabaseService.client
          .from('livraisons')
          .select()
          .eq('livreur_id', userId)
          .inFilter('statut', ['en_cours', 'en_attente_recuperation', 'acceptee'])
          .order('created_at', ascending: false);

      setState(() {
        _demandesAcceptees = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Erreur chargement demandes acceptées: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _demarrerCourse(Map<String, dynamic> livraison) async {
    final id = livraison['id']?.toString() ?? '';
    if (id.isEmpty) return;

    setState(() => _demarrantIds.add(id));
    try {
      // La livraison est déjà en statut "en_cours" côté DB, on navigue
      // directement vers l'onglet En cours de LivraisonScreen.
      if (!mounted) return;
      Navigator.pop(context); // Fermer cet écran
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const LivraisonScreen(ongletInitial: 2, hideHeaders: true), // onglet 'En cours'
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _demarrantIds.remove(id));
    }
  }

  String _formatDate(String? rawDate) {
    if (rawDate == null) return '';
    try {
      final dt = DateTime.parse(rawDate).toLocal();
      final now = DateTime.now();
      if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
        return "Aujourd'hui ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
      }
      return '${dt.day}/${dt.month} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return rawDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: Color(0xFF1A1A2E), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Demandes acceptées',
              style: TextStyle(
                color: Color(0xFF1A1A2E),
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            if (!_isLoading)
              Text(
                '${_demandesAcceptees.length} course${_demandesAcceptees.length != 1 ? 's' : ''} prête${_demandesAcceptees.length != 1 ? 's' : ''} à démarrer',
                style: const TextStyle(
                  color: Color(0xFF6B7280),
                  fontSize: 11,
                  fontWeight: FontWeight.normal,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded,
                color: Color(0xFF2196F3), size: 22),
            onPressed: _chargerDemandesAcceptees,
            tooltip: 'Actualiser',
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _isLoading
          ? _buildLoading()
          : _demandesAcceptees.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  color: const Color(0xFF2196F3),
                  onRefresh: _chargerDemandesAcceptees,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _demandesAcceptees.length,
                    itemBuilder: (context, index) =>
                        _buildCarteDemande(_demandesAcceptees[index]),
                  ),
                ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Color(0xFF2196F3)),
          SizedBox(height: 16),
          Text(
            'Chargement des demandes…',
            style: TextStyle(color: Color(0xFF6B7280), fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF2196F3).withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inbox_rounded,
                color: Color(0xFF2196F3),
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Aucune demande acceptée',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Les courses que vous avez acceptées apparaîtront ici. Acceptez une demande depuis l\'onglet Livraison pour commencer.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF6B7280),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _chargerDemandesAcceptees,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Actualiser'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2196F3),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarteDemande(Map<String, dynamic> livraison) {
    final id = livraison['id']?.toString() ?? '';
    final isDemarrant = _demarrantIds.contains(id);
    final client = livraison['acheteur_nom']?.toString() ??
        livraison['nom_client']?.toString() ??
        'Client';
    final adresseDepart =
        livraison['adresse_depart']?.toString() ?? 'Point de départ';
    final adresseArrivee = livraison['adresse_arrivee']?.toString() ??
        livraison['adresse']?.toString() ??
        'Destination';
    final natureColis = livraison['nature_colis']?.toString() ?? 'Colis';
    final montant = (livraison['frais_livraison'] as num?)?.toInt() ??
        (livraison['montant'] as num?)?.toInt() ??
        0;
    final nomBoutique =
        livraison['nom_boutique']?.toString() ?? 'Point de collecte';
    final dateStr = _formatDate(livraison['created_at']?.toString());

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2196F3).withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: const Color(0xFF2196F3).withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        children: [
          // ── En-tête coloré ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF2196F3).withValues(alpha: 0.08),
                  const Color(0xFF00BFA5).withValues(alpha: 0.05),
                ],
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF43A047).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF43A047),
                    size: 16,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Acceptée',
                  style: TextStyle(
                    color: Color(0xFF43A047),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Text(
                  dateStr,
                  style: const TextStyle(
                      color: Color(0xFF9CA3AF), fontSize: 11),
                ),
              ],
            ),
          ),

          // ── Corps ──
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Client + Boutique
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          client.isNotEmpty ? client[0].toUpperCase() : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            client,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Color(0xFF1A1A2E),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.store_rounded,
                                  size: 12, color: Color(0xFF9CA3AF)),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  nomBoutique,
                                  style: const TextStyle(
                                      fontSize: 11, color: Color(0xFF9CA3AF)),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Montant
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF43A047).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$montant FCFA',
                        style: const TextStyle(
                          color: Color(0xFF43A047),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Itinéraire
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F7FB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Column(
                        children: [
                          const Icon(Icons.circle,
                              size: 10, color: Color(0xFF43A047)),
                          Container(
                            width: 1,
                            height: 24,
                            color: const Color(0xFFD1D5DB),
                          ),
                          const Icon(Icons.location_on,
                              size: 14, color: Color(0xFFEF4444)),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              adresseDepart,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              adresseArrivee,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF1A1A2E),
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Nature du colis
                Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined,
                        size: 13, color: Color(0xFF2196F3)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Colis : $natureColis',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B7280),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── Bouton "À démarrer" ──
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isDemarrant
                        ? null
                        : () => _demarrerCourse(livraison),
                    icon: isDemarrant
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.play_circle_filled_rounded,
                            size: 20),
                    label: Text(
                      isDemarrant ? 'Démarrage…' : 'À démarrer',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        letterSpacing: 0.3,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDemarrant
                          ? const Color(0xFF9CA3AF)
                          : const Color(0xFF2196F3),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                      elevation: isDemarrant ? 0 : 2,
                      shadowColor:
                          const Color(0xFF2196F3).withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
