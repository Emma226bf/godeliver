import 'package:flutter/material.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  static const Color _primary = Color(0xFF2196F3);
  static const Color _teal = Color(0xFF00BFA5);
  static const Color _surface = Color(0xFFF4F7FB);
  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textGrey = Color(0xFF6B7280);

  // Compteurs de non-lus par onglet
  final List<int> _unread = [3, 1, 1, 2];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() => setState(() {}));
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
      // ── AppBar + TabBar sticky (ne bouge JAMAIS) ─────────────────────
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _textDark,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: _textDark,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all_rounded, color: _primary),
            tooltip: 'Tout marquer lu',
            onPressed: () => setState(() {
              for (int i = 0; i < _unread.length; i++) {
                _unread[i] = 0;
              }
            }),
          ),
        ],
        // ── TabBar FIXE dans la AppBar ────────────────────────────────
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: _primary,
              unselectedLabelColor: _textGrey,
              indicatorColor: _primary,
              indicatorWeight: 3,
              indicatorSize: TabBarIndicatorSize.tab,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w400,
                fontSize: 13,
              ),
              tabs: [
                _buildTab('Tout', Icons.notifications_none_rounded, 0),
                _buildTab('Promos', Icons.local_offer_outlined, 1),
                _buildTab('Commandes', Icons.shopping_bag_outlined, 2),
                _buildTab('Livraisons', Icons.local_shipping_outlined, 3),
              ],
            ),
          ),
        ),
      ),
      // ── Corps : TabBarView prend tout l'espace restant ────────────────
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

  // ─── Onglet avec badge non-lus ────────────────────────────────────────────
  Widget _buildTab(String label, IconData icon, int index) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 5),
          Text(label),
          if (_unread[index] > 0) ...[
            const SizedBox(width: 5),
            Container(
              width: 18,
              height: 18,
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${_unread[index]}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ONGLET 1 — Tout
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildToutTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      children: [
        _sectionLabel('🚨 Urgent'),
        _buildNotificationItem(
          icon: Icons.warning_amber_rounded,
          color: Colors.orange,
          title: 'Vérification requise',
          body: 'Veuillez confirmer votre numéro de téléphone.',
          time: 'Il y a 5 min',
          isNew: true,
        ),
        const SizedBox(height: 16),
        _sectionLabel('🕐 Récent'),
        _buildNotificationItem(
          icon: Icons.local_offer_rounded,
          color: Colors.redAccent,
          title: 'Promo Flash !',
          body: '-50% sur l\'électroménager aujourd\'hui seulement.',
          time: 'Il y a 2h',
          isNew: true,
        ),
        _buildNotificationItem(
          icon: Icons.shopping_cart_rounded,
          color: _primary,
          title: 'Commande expédiée',
          body: 'Votre commande #9920 est en route.',
          time: 'Il y a 4h',
          isNew: false,
        ),
        _buildNotificationItem(
          icon: Icons.check_circle_rounded,
          color: Colors.green,
          title: 'Livraison réussie',
          body: 'Merci d\'avoir utilisé GoDeliver !',
          time: 'Hier',
          isNew: false,
        ),
        const SizedBox(height: 16),
        _sectionLabel('📅 Plus ancien'),
        _buildNotificationItem(
          icon: Icons.card_giftcard_rounded,
          color: _teal,
          title: 'Bienvenue sur GoDeliver !',
          body: 'Découvrez nos offres et commencez à acheter.',
          time: 'Il y a 3 jours',
          isNew: false,
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ONGLET 2 — Promos
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildPromosTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildPromoCard(
          title: 'Offre Bienvenue',
          desc: '1 000 FCFA offerts sur votre première livraison.',
          code: 'WELCOME10',
          expiration: 'Expire dans 7 jours',
          gradient: const [Color(0xFF1565C0), Color(0xFF00BFA5)],
        ),
        const SizedBox(height: 14),
        _buildPromoCard(
          title: 'Super Samedi',
          desc: 'Livraison gratuite sur tous les articles textiles.',
          code: 'SAMEDI50',
          expiration: 'Expire dans 2 jours',
          gradient: const [Color(0xFF6D28D9), Color(0xFFEC4899)],
        ),
        const SizedBox(height: 14),
        _buildNotificationItem(
          icon: Icons.local_offer_rounded,
          color: Colors.orange,
          title: 'Vente flash Électro',
          body: '-30% sur tous les blenders et mixeurs.',
          time: 'Expire ce soir',
          isNew: true,
        ),
        _buildNotificationItem(
          icon: Icons.star_rounded,
          color: const Color(0xFFF59E0B),
          title: 'Offre fidélité',
          body: 'Vous avez accumulé 2 500 points. Échangez-les !',
          time: 'Il y a 1 jour',
          isNew: false,
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ONGLET 3 — Commandes
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildCommandesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildCommandeCard(
          numero: '#9921',
          produit: 'Faso Danfani x2',
          statut: 'En attente',
          statutColor: const Color(0xFFF59E0B),
          statutBg: const Color(0xFFFEF3C7),
          icon: Icons.hourglass_empty_rounded,
          time: 'Il y a 10 min',
          isNew: true,
        ),
        _buildCommandeCard(
          numero: '#9920',
          produit: 'Blender 750W',
          statut: 'Expédiée',
          statutColor: _primary,
          statutBg: const Color(0xFFE6F1FB),
          icon: Icons.local_shipping_outlined,
          time: 'Il y a 1h',
          isNew: false,
        ),
        _buildCommandeCard(
          numero: '#9918',
          produit: 'Robe dentelle',
          statut: 'Livrée ✓',
          statutColor: const Color(0xFF16A34A),
          statutBg: const Color(0xFFEAF3DE),
          icon: Icons.check_circle_rounded,
          time: 'Hier',
          isNew: false,
        ),
        _buildCommandeCard(
          numero: '#9915',
          produit: 'Riz Jasmine 5kg',
          statut: 'Annulée',
          statutColor: Colors.redAccent,
          statutBg: const Color(0xFFFEE2E2),
          icon: Icons.cancel_outlined,
          time: 'Il y a 3 jours',
          isNew: false,
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ONGLET 4 — Livraisons
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildLivraisonsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      children: [
        // Livraison en cours — card spéciale
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1565C0), Color(0xFF00BFA5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.delivery_dining_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Livraison en cours',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Spacer(),
                  Text(
                    'EN DIRECT',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Barre de progression
              Row(
                children: [
                  _progressDot(true, Icons.store_rounded),
                  _progressLine(true),
                  _progressDot(true, Icons.delivery_dining_rounded),
                  _progressLine(false),
                  _progressDot(false, Icons.home_rounded),
                ],
              ),
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Boutique',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  Text(
                    'Livreur',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Chez vous',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.person_rounded,
                    color: Colors.white70,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Issouf Compaoré  ·  Moto',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '~8 min',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        _buildNotificationItem(
          icon: Icons.location_on_rounded,
          color: Colors.redAccent,
          title: 'Presque arrivé !',
          body: 'Votre colis est à moins de 500m de chez vous.',
          time: 'Il y a 2 min',
          isNew: true,
        ),
        _buildNotificationItem(
          icon: Icons.directions_bike_rounded,
          color: _primary,
          title: 'Livreur en route',
          body: 'Issouf C. a récupéré votre colis #9920.',
          time: 'Il y a 15 min',
          isNew: true,
        ),
        _buildNotificationItem(
          icon: Icons.check_circle_rounded,
          color: Colors.green,
          title: 'Livraison réussie',
          body: 'Commande #9918 livrée. Donnez votre avis !',
          time: 'Hier',
          isNew: false,
        ),
      ],
    );
  }

  // ─── WIDGETS HELPERS ──────────────────────────────────────────────────────

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: _textGrey,
        ),
      ),
    );
  }

  Widget _buildNotificationItem({
    required IconData icon,
    required Color color,
    required String title,
    required String body,
    required String time,
    required bool isNew,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isNew ? Colors.white : Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isNew ? color.withValues(alpha: 0.2) : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _textDark,
                        ),
                      ),
                    ),
                    if (isNew)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Nouveau',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12,
                    color: _textGrey,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  time,
                  style: TextStyle(
                    fontSize: 10,
                    color: _textGrey.withValues(alpha: 0.6),
                  ),
                ),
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
    required String expiration,
    required List<Color> gradient,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: gradient[0].withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 22),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            desc,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Text(
                      'CODE : ',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    Text(
                      code,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                expiration,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCommandeCard({
    required String numero,
    required String produit,
    required String statut,
    required Color statutColor,
    required Color statutBg,
    required IconData icon,
    required String time,
    required bool isNew,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: statutBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: statutColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      numero,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statutBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        statut,
                        style: TextStyle(
                          fontSize: 10,
                          color: statutColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (isNew) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  produit,
                  style: const TextStyle(fontSize: 12, color: _textGrey),
                ),
                const SizedBox(height: 2),
                Text(
                  time,
                  style: TextStyle(
                    fontSize: 10,
                    color: _textGrey.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios_rounded,
            size: 14,
            color: _textGrey,
          ),
        ],
      ),
    );
  }

  // Progression livraison
  Widget _progressDot(bool done, IconData icon) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: done ? Colors.white : Colors.white.withValues(alpha: 0.3),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: 15,
        color: done ? _primary : Colors.white.withValues(alpha: 0.5),
      ),
    );
  }

  Widget _progressLine(bool done) {
    return Expanded(
      child: Container(
        height: 2,
        color: done ? Colors.white : Colors.white.withValues(alpha: 0.3),
      ),
    );
  }
}
