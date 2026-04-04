import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'profil_vendeur_screen.dart';
import 'home_acheteur_screen.dart';

class ProfilAcheteurScreen extends StatefulWidget {
  const ProfilAcheteurScreen({super.key});

  @override
  State<ProfilAcheteurScreen> createState() => _ProfilAcheteurScreenState();
}

class _ProfilAcheteurScreenState extends State<ProfilAcheteurScreen> {
  bool _notificationsEnabled = true;

  // Couleurs du thème harmonisées avec ProfilVendeurScreen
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
              builder: (_) => const HomeAcheteurScreen(),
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
            tooltip: 'Passer en mode vendeur',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfilVendeurScreen()),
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

            const SizedBox(height: 25),

            // ─── Divider Pointillé ───
            _buildDashedDivider(),

            const SizedBox(height: 25),

            // ─── Boutons d'Action Rapide ───
            _buildQuickActions(),

            const SizedBox(height: 30),

            // ─── Section Menu 1 ───
            _buildMenuSection([
              _buildMenuItem(
                icon: Icons.storefront_outlined,
                label: 'Abonnement',
                onTap: () {},
              ),
              _buildMenuItem(
                icon: Icons.credit_card_rounded,
                label: 'Paiements',
                onTap: () {},
              ),
              _buildMenuItem(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Feedback',
                onTap: () {},
              ),
              _buildMenuItem(
                icon: Icons.shopping_cart_outlined,
                label: 'Mes commandes',
                onTap: () {},
              ),
            ]),

            const SizedBox(height: 20),

            // ─── Section Menu 2 ───
            _buildMenuSection([
              _buildMenuItem(
                icon: Icons.info_outline_rounded,
                label: 'Centre d\'aide',
                onTap: () {},
              ),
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
                icon: Icons.logout_rounded,
                label: 'Se déconnecter',
                labelColor: Colors.redAccent,
                onTap: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                },
              ),
            ]),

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
          'Idogo Emmanuel',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: _textDark,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'emmaidogo6@gmail.com',
          style: TextStyle(fontSize: 14, color: _textGrey),
        ),
      ],
    );
  }

  Widget _buildDashedDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        children: List.generate(
          30,
          (index) => Expanded(
            child: Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              color: Colors.grey.withOpacity(0.3),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildCircularButton(Icons.favorite_border_rounded),
        const SizedBox(width: 20),
        _buildCircularButton(Icons.chat),
        const SizedBox(width: 20),
        _buildCircularButton(Icons.more_horiz_rounded),
      ],
    );
  }

  Widget _buildCircularButton(IconData icon) {
    return Container(
      width: 55,
      height: 55,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: _textGrey, size: 24),
    );
  }

  Widget _buildMenuSection(List<Widget> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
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
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    Color? labelColor,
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
        style: TextStyle(
          fontSize: 14, 
          fontWeight: FontWeight.w500, 
          color: labelColor ?? _textDark,
        ),
      ),
      trailing: trailing ?? const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _textGrey),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}
