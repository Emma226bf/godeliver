import 'dart:async';
import 'package:flutter/material.dart';
import 'profil_vendeur_screen.dart';
import 'notification_vendeur_screen.dart';
import 'nouvelle_annonce_screen.dart';
import 'detail_produit_screen.dart';
import 'chekete/liste_livreurs_screen.dart';
import '../services/supabase_service.dart';

// ─── Modèle produit ──────────────────────────────────────────────────────────
class Product {
  final String name;
  final String category;
  final String price;
  final IconData icon;
  const Product({
    required this.name,
    required this.category,
    required this.price,
    required this.icon,
  });
}

// ─── Modèle bannière ─────────────────────────────────────────────────────────
class BannerData {
  final String title;
  final String subtitle;
  final String buttonLabel;
  final List<Color> gradient;
  const BannerData({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.gradient,
  });
}

// ─── Écran principal ─────────────────────────────────────────────────────────
class HomeVendeurScreen extends StatefulWidget {
  const HomeVendeurScreen({super.key});

  @override
  State<HomeVendeurScreen> createState() => _HomeVendeurScreenState();
}

class _HomeVendeurScreenState extends State<HomeVendeurScreen>
    with TickerProviderStateMixin {
  int _selectedNavIndex = 0;
  int _selectedCategoryIndex = 0;
  int _cartCount = 0;

  // ── Commandes Supabase ──
  List<Map<String, dynamic>> _commandes = [];
  bool _loadingCommandes = false;

  late PageController _bannerController;
  int _currentBanner = 0;
  Timer? _bannerTimer;

  final List<BannerData> _banners = const [
    BannerData(
      title: 'Obtenez votre\nfibre orange à 0f',
      subtitle: 'Offre limitée',
      buttonLabel: 'En savoir plus',
      gradient: [Colors.black, Colors.orange, Colors.orange],
    ),
    BannerData(
      title: 'Reabonnez-vous a votre fibre CanalBox \ndès 15 000 FCFA',
      subtitle: 'Pour tout reabonnement',
      buttonLabel: 'Voir plus',
      gradient: [Colors.black, Colors.black, Colors.white],
    ),
    BannerData(
      title: 'Nouveautés\nTextile & Mode',
      subtitle: 'Découvrez la collection',
      buttonLabel: 'Voir tout',
      gradient: [Color(0xFF4527A0), Color(0xFF7C4DFF), Color(0xFF9575CD)],
    ),
    BannerData(
      title: 'Nouveautés\nTextile & Mode',
      subtitle: 'Découvrez la collection',
      buttonLabel: 'Voir tout',
      gradient: [Color(0xFF4527A0), Color(0xFF7C4DFF), Color(0xFF9575CD)],
    ),
  ];

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _bgLight = Color(0xFFF4F7FB);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);
  static const _border = Color(0xFFD1D5DB);
  static const _green = Color(0xFF43A047);

  final List<String> _categories = [
    'Tout', 'Vêtements', 'Électro-ménager', 'Textile', 'Aliments',
  ];

  final List<Product> _products = const [
    Product(name: 'Faso Danfani', category: 'Textile', price: '4 500 FCFA/m', icon: Icons.style_rounded),
    Product(name: 'Robe en laine', category: 'Vêtements', price: '3 000 FCFA', icon: Icons.checkroom_rounded),
    Product(name: 'Foutou banane', category: 'Aliments', price: '2 000 FCFA', icon: Icons.restaurant_rounded),
    Product(name: 'Fauteuils 3 places', category: 'Habitation', price: '90 000 FCFA', icon: Icons.weekend_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    _bannerController = PageController(viewportFraction: 0.92);
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      final next = (_currentBanner + 1) % _banners.length;
      _bannerController.animateToPage(next, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    });

    _loadCommandes();
  }

  @override
  void dispose() {
    _animController.dispose();
    _bannerController.dispose();
    _bannerTimer?.cancel();
    super.dispose();
  }

  // ── Charger les commandes depuis Supabase ──
  Future<void> _loadCommandes() async {
    setState(() => _loadingCommandes = true);
    try {
      final data = await SupabaseService.fetchCommandesVendeur();
      setState(() => _commandes = data);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur chargement commandes: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _loadingCommandes = false);
    }
  }

  Future<void> _validerCommande(String orderId) async {
    try {
      await SupabaseService.validerCommande(orderId);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Commande validée ✅'), backgroundColor: Colors.green),
      );
      _loadCommandes();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _annulerCommande(String orderId) async {
    try {
      await SupabaseService.annulerCommandeVendeur(orderId);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Commande annulée'), backgroundColor: Colors.orange),
      );
      _loadCommandes();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // ─── BUILD ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: _selectedNavIndex == 2
                    ? _buildCommandesTab()
                    : SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildTopBar(),
                            const SizedBox(height: 16),
                            _buildBannerCarousel(),
                            const SizedBox(height: 24),
                            _buildSectionTitle('Catégories'),
                            const SizedBox(height: 12),
                            _buildCategoryChips(),
                            const SizedBox(height: 24),
                            _buildSectionTitle('Populaires'),
                            const SizedBox(height: 12),
                            _buildProductsGrid(),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _selectedNavIndex == 0 ? _buildFabCart() : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  // ─── Onglet Commandes ─────────────────────────────────────────────────────
  Widget _buildCommandesTab() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          color: Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Mes Commandes', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _textDark)),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: _blue),
                onPressed: _loadCommandes,
              ),
            ],
          ),
        ),
        Expanded(
          child: _loadingCommandes
              ? const Center(child: CircularProgressIndicator())
              : _commandes.isEmpty
                  ? _buildEmptyCommandes()
                  : RefreshIndicator(
                      onRefresh: _loadCommandes,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _commandes.length,
                        itemBuilder: (_, i) => _buildCommandeCard(_commandes[i]),
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildEmptyCommandes() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox_outlined, size: 72, color: _textGrey.withOpacity(0.4)),
          const SizedBox(height: 16),
          const Text('Aucune commande pour l\'instant', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textDark)),
          const SizedBox(height: 8),
          Text('Les nouvelles commandes apparaîtront ici.', style: TextStyle(color: _textGrey, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildCommandeCard(Map<String, dynamic> item) {
    final order = item['order'] ?? {};
    final product = item['product'] ?? {};
    final buyer = order['buyer'] ?? {};
    final orderId = order['id'] ?? '';
    final statut = order['statut'] ?? 'en_attente';
    final productName = product['name'] ?? 'Produit';
    final quantite = item['quantite'] ?? 1;
    final prixUnitaire = item['prix_unitaire'] ?? 0;
    final buyerName = '${buyer['first_name'] ?? ''} ${buyer['last_name'] ?? ''}'.trim();

    Color statutColor;
    IconData statutIcon;
    switch (statut) {
      case 'validee':
        statutColor = _green;
        statutIcon = Icons.check_circle_outline;
        break;
      case 'annulee':
        statutColor = Colors.red;
        statutIcon = Icons.cancel_outlined;
        break;
      case 'en_cours':
        statutColor = Colors.orange;
        statutIcon = Icons.local_shipping_outlined;
        break;
      default:
        statutColor = _blue;
        statutIcon = Icons.hourglass_empty_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(productName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _textDark), overflow: TextOverflow.ellipsis),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: statutColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statutIcon, size: 12, color: statutColor),
                    const SizedBox(width: 4),
                    Text(statut, style: TextStyle(fontSize: 11, color: statutColor, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Infos
          Row(
            children: [
              const Icon(Icons.person_outline, size: 14, color: _textGrey),
              const SizedBox(width: 4),
              Text(buyerName.isNotEmpty ? buyerName : 'Acheteur', style: const TextStyle(fontSize: 13, color: _textGrey)),
              const Spacer(),
              Text('Qté: $quantite', style: const TextStyle(fontSize: 13, color: _textGrey)),
              const SizedBox(width: 12),
              Text('${prixUnitaire.toStringAsFixed(0)} FCFA', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _blue)),
            ],
          ),
          // Boutons si en attente
          if (statut == 'en_attente') ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _annulerCommande(orderId),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Annuler'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _validerCommande(orderId),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Valider'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ─── Top Bar ──────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _iconButton(Icons.menu_rounded, onTap: () {}),
          const Text('GoDeliver', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _blue, letterSpacing: 0.3)),
          _iconButton(Icons.search_rounded, onTap: () {}),
        ],
      ),
    );
  }

  Widget _iconButton(IconData icon, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Icon(icon, size: 20, color: _textDark),
      ),
    );
  }

  Widget _buildBannerCarousel() {
    return Column(
      children: [
        SizedBox(
          height: 140,
          child: PageView.builder(
            controller: _bannerController,
            itemCount: _banners.length,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (i) => setState(() => _currentBanner = i),
            itemBuilder: (_, i) => _buildBannerSlide(_banners[i]),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (i) {
            final active = i == _currentBanner;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: active ? _banners[_currentBanner].gradient[1] : const Color(0xFFBBCCDD),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildBannerSlide(BannerData b) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: b.gradient),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: b.gradient[1].withOpacity(0.35), blurRadius: 18, offset: const Offset(0, 7))],
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(right: -25, top: -25, child: Container(width: 130, height: 130, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.09)))),
            Positioned(right: 15, bottom: -35, child: Container(width: 95, height: 95, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.06)))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.subtitle, style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.4)),
                      const SizedBox(height: 4),
                      Text(b.title, style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.bold, height: 1.35)),
                    ],
                  ),
                  GestureDetector(
                    onTap: () {},
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                      child: Text(b.buttonLabel, style: TextStyle(color: b.gradient[0], fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _textDark)),
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        physics: const BouncingScrollPhysics(),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final selected = i == _selectedCategoryIndex;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategoryIndex = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                gradient: selected ? const LinearGradient(colors: [_blue, Color(0xFF42A5F5)]) : null,
                color: selected ? null : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: selected ? Colors.transparent : _border, width: 1),
                boxShadow: selected ? [BoxShadow(color: _blue.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))] : [],
              ),
              child: Text(_categories[i], style: TextStyle(fontSize: 13, fontWeight: selected ? FontWeight.w600 : FontWeight.w400, color: selected ? Colors.white : _textGrey)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: _products.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 14, childAspectRatio: 0.82,
        ),
        itemBuilder: (_, i) => _buildProductCard(_products[i]),
      ),
    );
  }

  Widget _buildProductCard(Product p) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(color: Color(0xFFF0F6FF), borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
              child: Center(child: Icon(p.icon, size: 52, color: _blue.withOpacity(0.55))),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(p.category, style: const TextStyle(fontSize: 11, color: _textGrey, fontWeight: FontWeight.w400)),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailProduitScreen(productName: p.name, productPrice: p.price, category: p.category, icon: p.icon))),
                      child: const Icon(Icons.more_horiz, size: 18, color: _textGrey),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: _textDark)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(p.price, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _textDark))),
                    GestureDetector(
                      onTap: () => setState(() => _cartCount++),
                      child: Container(
                        width: 30, height: 30,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_blue, _teal]),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [BoxShadow(color: _blue.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2))],
                        ),
                        child: const Icon(Icons.add, color: Colors.white, size: 15),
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

  Widget _buildFabCart() {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NouvelleAnnonceScreen())),
      child: Container(
        width: 56, height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_blue, _teal]),
          boxShadow: [BoxShadow(color: _blue.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 5))],
        ),
        child: const Icon(Icons.add, color: Colors.white, size: 45),
      ),
    );
  }

  Widget _buildBottomBar() {
    final items = [
      (Icons.home_rounded, 'Accueil'),
      (Icons.people_rounded, 'Livreurs'),
      (Icons.receipt_long_rounded, 'Commandes'), // ← modifié
      (Icons.person_rounded, 'Profil'),
    ];

    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      color: const Color(0xFF1565C0),
      elevation: 0,
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            ...items.sublist(0, 2).asMap().entries.map((e) {
              return Expanded(child: _navItem(e.value.$1, e.value.$2, e.key));
            }),
            const Expanded(child: SizedBox()),
            ...items.sublist(2).asMap().entries.map((e) {
              return Expanded(child: _navItem(e.value.$1, e.value.$2, e.key + 2));
            }),
          ],
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final selected = _selectedNavIndex == index;
    return GestureDetector(
      onTap: () {
        switch (index) {
          case 1:
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ListeLivreursScreen()));
            setState(() => _selectedNavIndex = index);
            break;
          case 2:
            setState(() => _selectedNavIndex = index);
            _loadCommandes();
            break;
          case 3:
            Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilVendeurScreen()));
            break;
          default:
            setState(() => _selectedNavIndex = index);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: selected ? Colors.white : Colors.white.withOpacity(0.55), size: 22),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(fontSize: 10, fontWeight: selected ? FontWeight.w600 : FontWeight.w400, color: selected ? Colors.white : Colors.white.withOpacity(0.55)),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}