import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';

class AdminRecompensesTab extends StatefulWidget {
  const AdminRecompensesTab({super.key});

  @override
  State<AdminRecompensesTab> createState() => _AdminRecompensesTabState();
}

class _AdminRecompensesTabState extends State<AdminRecompensesTab> {
  int _activeTab = 0;
  bool _loading = true;
  List<Map<String, dynamic>> _defis = [];
  List<Map<String, dynamic>> _gainsRecents = [];

  final _titreCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _objectifCtrl = TextEditingController(text: '5');
  final _primeFcfaCtrl = TextEditingController(text: '1500');
  final _pointsCtrl = TextEditingController(text: '150');
  String _typeDefi = 'quotidien';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    _descCtrl.dispose();
    _objectifCtrl.dispose();
    _primeFcfaCtrl.dispose();
    _pointsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final defisResp = await SupabaseService.client
          .from('defis')
          .select('*')
          .order('created_at', ascending: false);

      final gainsResp = await SupabaseService.client
          .from('livreur_gains')
          .select('*, profiles(first_name, last_name)')
          .order('created_at', ascending: false)
          .limit(20);

      if (mounted) {
        setState(() {
          _defis = List<Map<String, dynamic>>.from(defisResp);
          _gainsRecents = List<Map<String, dynamic>>.from(gainsResp);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _creerDefi() async {
    if (_titreCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez saisir un titre pour le défi')),
      );
      return;
    }

    try {
      await SupabaseService.client.from('defis').insert({
        'titre': _titreCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'type': _typeDefi,
        'objectif': int.tryParse(_objectifCtrl.text) ?? 5,
        'recompense_fcfa': int.tryParse(_primeFcfaCtrl.text) ?? 1000,
        'recompense_points': int.tryParse(_pointsCtrl.text) ?? 100,
        'actif': true,
      });

      _titreCtrl.clear();
      _descCtrl.clear();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Défi créé avec succès !'), backgroundColor: Color(0xFF00BFA5)),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur création: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _toggleDefiActif(String id, bool actuel) async {
    try {
      await SupabaseService.client.from('defis').update({'actif': !actuel}).eq('id', id);
      _loadData();
    } catch (_) {}
  }

  Future<void> _supprimerDefi(String id) async {
    try {
      await SupabaseService.client.from('defis').delete().eq('id', id);
      _loadData();
    } catch (_) {}
  }

  void _ouvrirModalCreationDefi() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          top: 20,
          left: 20,
          right: 20,
        ),
        child: StatefulBuilder(
          builder: (context, setModalState) => SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Nouveau Défi Livreur',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _titreCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Titre du Défi',
                    hintText: 'Ex: Sprint du Lundi',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Ex: Effectue 5 livraisons avant 18h',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _typeDefi,
                  decoration: const InputDecoration(
                    labelText: 'Type de Défi',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'quotidien', child: Text('Quotidien')),
                    DropdownMenuItem(value: 'hebdomadaire', child: Text('Hebdomadaire')),
                    DropdownMenuItem(value: 'special', child: Text('Événement Spécial')),
                  ],
                  onChanged: (val) {
                    if (val != null) setModalState(() => _typeDefi = val);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _objectifCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Objectif (Livraisons)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _primeFcfaCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Prime (FCFA)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pointsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Bonus Points (PTS)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _creerDefi,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00BFA5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('PUBLIER LE DÉFI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Tab Selector Row
        Row(
          children: [
            _buildTabButton(0, '🎯 Défis Actifs', Icons.ads_click),
            const SizedBox(width: 12),
            _buildTabButton(1, '📜 Historique Gains', Icons.history),
          ],
        ),
        const SizedBox(height: 20),

        if (_loading)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator(color: Color(0xFF00BFA5))),
          )
        else if (_activeTab == 0)
          _buildDefisView()
        else
          _buildGainsView(),
      ],
    );
  }

  Widget _buildTabButton(int index, String title, IconData icon) {
    final active = _activeTab == index;
    return ElevatedButton.icon(
      onPressed: () => setState(() => _activeTab = index),
      icon: Icon(icon, size: 18),
      label: Text(title),
      style: ElevatedButton.styleFrom(
        backgroundColor: active ? const Color(0xFF1565C0) : Colors.grey[200],
        foregroundColor: active ? Colors.white : Colors.black87,
        elevation: active ? 2 : 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  Widget _buildDefisView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Gestion des Défis Livreurs',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E)),
            ),
            ElevatedButton.icon(
              onPressed: _ouvrirModalCreationDefi,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Nouveau Défi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00BFA5),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_defis.isEmpty)
          Container(
            padding: const EdgeInsets.all(30),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: const Text('Aucun défi personnalisé dans Supabase. Clique sur "Nouveau Défi" pour en ajouter un !'),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _defis.length,
            itemBuilder: (context, index) {
              final d = _defis[index];
              final bool actif = d['actif'] ?? true;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: actif ? const Color(0xFF00BFA5).withValues(alpha: 0.15) : Colors.grey[200],
                    child: Icon(
                      Icons.emoji_events,
                      color: actif ? const Color(0xFF00BFA5) : Colors.grey,
                    ),
                  ),
                  title: Text(
                    d['titre'] ?? 'Sans titre',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${d['description'] ?? ''}\nObjectif: ${d['objectif']} livraisons • Prime: ${d['recompense_fcfa']} FCFA + ${d['recompense_points']} PTS',
                    style: const TextStyle(fontSize: 12),
                  ),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: actif,
                        activeColor: const Color(0xFF00BFA5),
                        onChanged: (_) => _toggleDefiActif(d['id'], actif),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _supprimerDefi(d['id']),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildGainsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Historique des Récompenses Distribuées',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E)),
        ),
        const SizedBox(height: 14),
        if (_gainsRecents.isEmpty)
          Container(
            padding: const EdgeInsets.all(30),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: const Text('Aucune récompense réclamée pour le moment.'),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _gainsRecents.length,
            itemBuilder: (context, index) {
              final g = _gainsRecents[index];
              final profile = g['profiles'];
              final nom = profile != null ? '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}'.trim() : 'Livreur';

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: const Icon(Icons.card_giftcard, color: Color(0xFFFFB300)),
                  title: Text(nom.isEmpty ? 'Livreur' : nom, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${g['type']} • ${g['description'] ?? ''}'),
                  trailing: Text(
                    '+${g['montant_fcfa']} FCFA',
                    style: const TextStyle(color: Color(0xFF00BFA5), fontWeight: FontWeight.bold),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
