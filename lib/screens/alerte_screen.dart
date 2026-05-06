import 'package:flutter/material.dart';

class AlerteScreen extends StatefulWidget {
  const AlerteScreen({super.key});

  @override
  State<AlerteScreen> createState() => _AlerteScreenState();
}

class _AlerteScreenState extends State<AlerteScreen> with TickerProviderStateMixin {
  late TabController _tabController;

  static const Color _primary = Color(0xFF2196F3);
  static const Color _surface = Color(0xFFF4F7FB);
  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textGrey = Color(0xFF6B7280);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _textDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Alertes & Centre d\'infos',
            style: TextStyle(color: _textDark, fontWeight: FontWeight.bold, fontSize: 18)),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: _primary,
          unselectedLabelColor: _textGrey,
          indicatorColor: _primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: 'Tout', icon: Icon(Icons.notifications_none_rounded, size: 20)),
            Tab(text: 'Promos', icon: Icon(Icons.local_offer_outlined, size: 20)),
            Tab(text: 'Commandes', icon: Icon(Icons.shopping_bag_outlined, size: 20)),
            Tab(text: 'Livraisons', icon: Icon(Icons.local_shipping_outlined, size: 20)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildToutTab(),
          _buildPromosTab(),
          _buildCommandesTab(),
          _buildLivraisonsTab(),
        ],
      ),
    );
  }

  Widget _buildToutTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader('Urgent'),
        _buildAlerteItem(
          icon: Icons.warning_amber_rounded,
          color: Colors.orange,
          title: 'Vérification requise',
          body: 'Veuillez confirmer votre numéro de téléphone pour continuer.',
          time: 'Il y a 5 min',
          isNew: true,
        ),
        const SizedBox(height: 20),
        _buildSectionHeader('Récent'),
        _buildAlerteItem(
          icon: Icons.local_offer_rounded,
          color: Colors.redAccent,
          title: 'Promo Flash !',
          body: '-50% sur l\'électroménager aujourd\'hui seulement.',
          time: 'Il y a 2h',
          isNew: true,
        ),
        _buildAlerteItem(
          icon: Icons.shopping_cart_rounded,
          color: _primary,
          title: 'Commande expédiée',
          body: 'Votre commande #9920 est en route.',
          time: 'Il y a 4h',
          isNew: false,
        ),
        _buildAlerteItem(
          icon: Icons.check_circle_rounded,
          color: Colors.green,
          title: 'Livraison réussie',
          body: 'Merci d\'avoir utilisé GoDeliver !',
          time: 'Hier',
          isNew: false,
        ),
      ],
    );
  }

  Widget _buildPromosTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildPromoCard(
          title: 'Offre Bienvenue',
          desc: '1000 FCFA offerts sur votre première livraison.',
          code: 'WELCOME10',
          gradient: const [Color(0xFF1565C0), Color(0xFF00BFA5)],
        ),
        const SizedBox(height: 16),
        _buildAlerteItem(
          icon: Icons.local_offer_rounded,
          color: Colors.orange,
          title: 'Super Samedi',
          body: 'Livraison gratuite sur tous les articles textiles.',
          time: 'Expire dans 2 jours',
          isNew: true,
        ),
      ],
    );
  }

  Widget _buildCommandesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildAlerteItem(
          icon: Icons.hourglass_empty_rounded,
          color: Colors.blueGrey,
          title: 'En attente',
          body: 'Commande #9921 attend confirmation du vendeur.',
          time: 'Il y a 10 min',
          isNew: true,
        ),
        _buildAlerteItem(
          icon: Icons.shopping_bag_rounded,
          color: _primary,
          title: 'Prêt pour ramassage',
          body: 'Le vendeur a préparé votre colis #9920.',
          time: 'Il y a 1h',
          isNew: false,
        ),
      ],
    );
  }

  Widget _buildLivraisonsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildAlerteItem(
          icon: Icons.directions_bike_rounded,
          color: _primary,
          title: 'Livreur en route',
          body: 'Issouf C. récupère votre colis.',
          time: 'En cours',
          isNew: true,
        ),
        _buildAlerteItem(
          icon: Icons.location_on_rounded,
          color: Colors.redAccent,
          title: 'Presque arrivé',
          body: 'Votre colis est à moins de 500m.',
          time: 'Il y a 2 min',
          isNew: true,
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _textGrey)),
    );
  }

  Widget _buildAlerteItem({
    required IconData icon,
    required Color color,
    required String title,
    required String body,
    required String time,
    required bool isNew,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _textDark)),
                    if (isNew)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: _primary, borderRadius: BorderRadius.circular(10)),
                        child: const Text('Nouveau', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(body, style: const TextStyle(fontSize: 12, color: _textGrey, height: 1.4)),
                const SizedBox(height: 8),
                Text(time, style: TextStyle(fontSize: 10, color: _textGrey.withOpacity(0.6))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromoCard({
    required String title,
    required String desc,
    required String code,
    required List<Color> gradient,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: gradient[0].withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 24),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(desc, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 13)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('CODE: ', style: TextStyle(color: Colors.white70, fontSize: 12)),
                Text(code, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
