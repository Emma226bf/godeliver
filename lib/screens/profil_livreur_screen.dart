import 'package:flutter/material.dart';
import 'stats_livreur_screen.dart';
import 'login_screen.dart';

class ProfilLivreurScreen extends StatefulWidget {
  const ProfilLivreurScreen({super.key});

  @override
  State<ProfilLivreurScreen> createState() => _ProfilLivreurScreenState();
}

class _ProfilLivreurScreenState extends State<ProfilLivreurScreen> {
  bool _notificationsEnabled = true;
  String _selectedLanguage = 'Français';
  String _selectedTheme = 'Clair';
  bool _isAvailable = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Photo de couverture + photo de profil ──
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                // Couverture
                Container(
                  height: 180,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF2979FF), Color(0xFF1565C0)],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: -20,
                        right: -20,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -10,
                        left: 20,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.08),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: GestureDetector(
                          onTap: () {},
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.camera_alt,
                                    color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  'Couverture',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Photo de profil
                Positioned(
                  bottom: -45,
                  child: Stack(
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: Colors.white, width: 3),
                          color: const Color(0xFFE0E0E0),
                        ),
                        child: const CircleAvatar(
                          backgroundColor: Color(0xFFE0E0E0),
                          child: Icon(Icons.person,
                              size: 50, color: Colors.grey),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () {},
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF2979FF),
                            ),
                            child: const Icon(Icons.camera_alt,
                                color: Colors.white, size: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 55),

            // ── Nom, email ──
            const Text(
              'Madi Konaté',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'madi.konate@gmail.com',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 12),

            // Bouton Edit profile
            OutlinedButton(
              onPressed: () {},
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF2979FF)),
                foregroundColor: const Color(0xFF2979FF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 8),
              ),
              child: const Text(
                'Modifier profil',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),

            const SizedBox(height: 20),

            // ── Stats livreur ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStat(
                        '47', 'Livraisons', Icons.delivery_dining),
                    _buildDivider(),
                    _buildStat('4.8 ⭐', 'Note', Icons.star_rounded),
                    _buildDivider(),
                    _buildStat('320 km', 'Distance', Icons.route),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Statut disponibilité ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isAvailable
                            ? const Color(0xFF43A047)
                            : Colors.red,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isAvailable ? 'Disponible' : 'Occupé',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _isAvailable
                              ? const Color(0xFF43A047)
                              : Colors.red,
                        ),
                      ),
                    ),
                    Switch(
                      value: _isAvailable,
                      onChanged: (val) =>
                          setState(() => _isAvailable = val),
                      activeColor: const Color(0xFF43A047),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Payment info ──
            _buildSection(
              title: 'Paiement',
              items: [
                _buildMenuItem(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Solde',
                  trailing: const Text(
                    '7 500 FCFA',
                    style: TextStyle(
                      color: Color(0xFF2979FF),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.history,
                  label: 'Historique paiements',
                  onTap: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                const StatsLivreurScreen()));
                  },
                ),
                _buildMenuItem(
                  icon: Icons.credit_card,
                  label: 'Méthodes de paiement',
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Settings ──
            _buildSection(
              title: 'Paramètres',
              items: [
                _buildMenuItem(
                  icon: Icons.language,
                  label: 'Langue',
                  trailing: DropdownButton<String>(
                    value: _selectedLanguage,
                    underline: const SizedBox(),
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 13),
                    items: ['Français', 'English']
                        .map((e) => DropdownMenuItem(
                            value: e, child: Text(e)))
                        .toList(),
                    onChanged: (val) =>
                        setState(() => _selectedLanguage = val!),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.palette_outlined,
                  label: 'Thème',
                  trailing: DropdownButton<String>(
                    value: _selectedTheme,
                    underline: const SizedBox(),
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 13),
                    items: ['Clair', 'Sombre']
                        .map((e) => DropdownMenuItem(
                            value: e, child: Text(e)))
                        .toList(),
                    onChanged: (val) =>
                        setState(() => _selectedTheme = val!),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.notifications_outlined,
                  label: 'Notifications',
                  trailing: Switch(
                    value: _notificationsEnabled,
                    onChanged: (val) =>
                        setState(() => _notificationsEnabled = val),
                    activeColor: const Color(0xFF2979FF),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.headset_mic_outlined,
                  label: 'Contact support',
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Gestion livreur ──
            _buildSection(
              title: 'Gestion livreur',
              items: [
                _buildMenuItem(
                  icon: Icons.map_outlined,
                  label: 'Zone de livraison',
                ),
                _buildMenuItem(
                  icon: Icons.directions_bike_outlined,
                  label: 'Mon engin',
                ),
                _buildMenuItem(
                  icon: Icons.badge_outlined,
                  label: 'Mes documents',
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Déconnexion ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                          builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text(
                    'Déconnexion',
                    style: TextStyle(color: Colors.red),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding:
                        const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF2979FF), size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: Color(0xFF1A1A2E),
          ),
        ),
        const SizedBox(height: 2),
        Text(label,
            style:
                const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
        width: 1, height: 40, color: Colors.grey.shade300);
  }

  Widget _buildSection(
      {required String title, required List<Widget> items}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 12),
            ...items,
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: const Color(0xFF555555)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ),
            trailing ??
                const Icon(Icons.chevron_right,
                    color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }
}
