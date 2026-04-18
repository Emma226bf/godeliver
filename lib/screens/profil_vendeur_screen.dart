import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'profil_acheteur_screen.dart';
import 'home_vendeur_screen.dart';
import 'home_acheteur_screen.dart';
import 'interface_vendeur_screen.dart';
class ProfilVendeurScreen extends StatefulWidget {
  const ProfilVendeurScreen({super.key});

  @override
  State<ProfilVendeurScreen> createState() => _ProfilVendeurScreenState();
}

class _ProfilVendeurScreenState extends State<ProfilVendeurScreen> {
  bool _notificationsEnabled = true;
  String _selectedLanguage = 'Français';
  String _selectedTheme = 'Clair';

  // Couleurs du thème (cohérentes avec les autres écrans)
  static const Color _primaryColor = Color(0xFF2196F3); // Bleu
  static const Color _accentColor = Color(0xFF00BFA5);  // Teal/Vert
  static const Color _backgroundColor = Color(0xFFF4F7FB);
  static const Color _cardColor = Colors.white;
  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textGrey = Color(0xFF6B7280);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _textDark, size: 20),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder:(_) => const HomeVendeurScreen(),
            ),
          ),
        ),
        title: const Text(
          'Profil',
          style: TextStyle(color: _textDark, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_alt_rounded, color: _primaryColor),
            tooltip: 'Passer en mode acheteur',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfilAcheteurScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.more_horiz_rounded, color: _textDark),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            const SizedBox(height: 10),
            // ─── Header Profil ───
            _buildProfileHeader(),

            const SizedBox(height: 30),

            // ─── Statistiques ───
            _buildStatsSection(),

            const SizedBox(height: 24),

            // ─── Menu Sections ───
            _buildMenuSection(
              title: 'Ma Boutique',
              items: [
                _buildMenuItem(
                  icon: Icons.storefront_rounded,
                  label: 'Paramètres boutique',
                  onTap: () {},
                ),
                _buildMenuItem(
                  icon: Icons.inventory_2_outlined,
                  label: 'Gérer mes produits',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const InterfaceVendeurScreen(),
                      ),
                    );
                  },
                ),
                _buildMenuItem(
                  icon: Icons.analytics_outlined,
                  label: 'Rapports de ventes',
                  onTap: () {},
                ),
              ],
            ),

            const SizedBox(height: 16),

            _buildMenuSection(
              title: 'Compte & Paiements',
              items: [
                _buildMenuItem(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Portefeuille',
                  trailing: const Text(
                    '45 000 FCFA',
                    style: TextStyle(color: _primaryColor, fontWeight: FontWeight.bold),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.payments_outlined,
                  label: 'Historique des transactions',
                ),
                _buildMenuItem(
                  icon: Icons.credit_card_rounded,
                  label: 'Méthodes de retrait',
                ),
              ],
            ),

            const SizedBox(height: 16),

            _buildMenuSection(
              title: 'Préférences',
              items: [
                _buildMenuItem(
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifications',
                  trailing: Switch.adaptive(
                    value: _notificationsEnabled,
                    activeColor: _accentColor,
                    onChanged: (val) => setState(() => _notificationsEnabled = val),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.language_rounded,
                  label: 'Langue',
                  trailing: DropdownButton<String>(
                    value: _selectedLanguage,
                    underline: const SizedBox(),
                    items: ['Français', 'English']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 13))))
                        .toList(),
                    onChanged: (val) => setState(() => _selectedLanguage = val!),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.help_outline_rounded,
                  label: 'Centre d\'aide',
                ),
              ],
            ),

            const SizedBox(height: 32),

            // ─── Bouton Déconnexion ───
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                  label: const Text(
                    'Se déconnecter',
                    style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.redAccent.withOpacity(0.2)),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [_primaryColor, _accentColor],
                ),
                boxShadow: [
                  BoxShadow(
                    color: _primaryColor.withOpacity(0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const CircleAvatar(
                radius: 50,
                backgroundColor: Colors.white,
                child: Icon(Icons.person_rounded, size: 60, color: Color(0xFFE0E0E0)),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
              ),
              child: const Icon(Icons.camera_alt_rounded, size: 18, color: _primaryColor),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Boutique Sahel',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: _textDark,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'sahel.store@godeliver.com',
          style: TextStyle(fontSize: 14, color: _textGrey),
        ),
      ],
    );
  }

  Widget _buildStatsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem('5', 'Produits', Icons.inventory_rounded),
            _buildVerticalDivider(),
            _buildStatItem('12', 'Ventes', Icons.shopping_bag_rounded),
            _buildVerticalDivider(),
            _buildStatItem('2.9', 'Note', Icons.star_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: _accentColor, size: 20),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _textDark,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: _textGrey),
        ),
      ],
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      height: 30,
      width: 1,
      color: Colors.grey.withOpacity(0.2),
    );
  }

  Widget _buildMenuSection({required String title, required List<Widget> items}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: _textDark,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: items,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _backgroundColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: _primaryColor),
      ),
      title: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _textDark),
      ),
      trailing: trailing ?? const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _textGrey),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}
