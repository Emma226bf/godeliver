import 'package:flutter/material.dart';
import '../../services/abonnement_service.dart';
import '../../services/supabase_service.dart';
import 'detail_boutique_screen.dart';

class AbonnementsAcheteurScreen extends StatefulWidget {
  const AbonnementsAcheteurScreen({super.key});

  @override
  State<AbonnementsAcheteurScreen> createState() =>
      _AbonnementsAcheteurScreenState();
}

class _AbonnementsAcheteurScreenState extends State<AbonnementsAcheteurScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _abonnements = [];

  static const _blue = Color(0xFF2196F3);
  static const _bgLight = Color(0xFFF4F7FB);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);

  @override
  void initState() {
    super.initState();
    _loadAbonnements();
  }

  Future<void> _loadAbonnements() async {
    setState(() => _isLoading = true);
    try {
      final data = await AbonnementService.getAbonnements();
      if (mounted) {
        setState(() {
          _abonnements = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Erreur lors du chargement des abonnements: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  String? _errorMessage;

  Future<void> _seDesabonner(String vendeurId, String nom) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Se désabonner'),
        content: Text('Voulez-vous vraiment vous désabonner de $nom ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Se désabonner', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await AbonnementService.nePlusSuivreVendeur(vendeurId);
        _loadAbonnements();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Vous ne suivez plus $nom')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Erreur lors du désabonnement')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: _textDark),
        title: const Text(
          'Mes Abonnements',
          style: TextStyle(
            color: _textDark,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _blue));
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Erreur: $_errorMessage',
            style: const TextStyle(color: Colors.red, fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_abonnements.isEmpty) {
      return _buildEmptyState();
    }

    return _buildList();
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.storefront_outlined, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text(
            'Aucun abonnement',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Vous ne suivez aucun vendeur pour le moment.',
            style: TextStyle(color: _textGrey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _abonnements.length,
      itemBuilder: (context, index) {
        final abo = _abonnements[index];
        final profile = abo['profiles'];
        if (profile == null) return const SizedBox.shrink();

        final vendeurId = abo['followed_id'];
        String shopName = '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}'.trim();
        if (shopName.isEmpty) shopName = 'Boutique';
        final avatarUrl = profile['avatar_url'];

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: CircleAvatar(
              radius: 30,
              backgroundColor: _blue.withOpacity(0.1),
              backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
              child: avatarUrl == null
                  ? const Icon(Icons.storefront, color: _blue)
                  : null,
            ),
            title: Text(
              shopName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Text(
              'Abonné depuis le ${abo['created_at'] != null ? abo['created_at'].substring(0, 10) : ''}',
              style: const TextStyle(color: _textGrey, fontSize: 12),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.person_remove_rounded, color: Colors.red),
              onPressed: () => _seDesabonner(vendeurId, shopName),
              tooltip: 'Se désabonner',
            ),
            onTap: () async {
              try {
                showDialog(
                  context: context, 
                  barrierDismissible: false,
                  builder: (context) => const Center(child: CircularProgressIndicator(color: _blue)),
                );
                
                final shopData = await SupabaseService.client
                    .from('shops')
                    .select('id, photo_url')
                    .eq('owner_id', vendeurId)
                    .maybeSingle();
                    
                if (mounted) Navigator.pop(context);
                
                if (shopData != null && mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => DetailBoutiqueScreen(
                        boutiqueId: shopData['id'],
                        boutiqueName: shopName,
                        logoUrl: shopData['photo_url'] ?? avatarUrl ?? '',
                      ),
                    ),
                  );
                } else {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Boutique introuvable pour ce vendeur.")),
                    );
                  }
                }
              } catch (e) {
                if (mounted) Navigator.pop(context);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Erreur: $e")),
                  );
                }
              }
            },
          ),
        );
      },
    );
  }
}
