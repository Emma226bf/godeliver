part of '../admin_dashboard_screen.dart';

extension _AdminSupportTab on _AdminDashboardScreenState {
  Widget _buildSupportView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_bleu, _vert]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.help_outline_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Support & Aide',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E)),
                ),
                Text(
                  'Assistance et documentation',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Foire Aux Questions (FAQ)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
                    const SizedBox(height: 16),
                    _buildFaqItem('Comment ajouter un nouvel admin ?', 'Rendez-vous dans la section Utilisateurs, sélectionnez un compte existant et changez son rôle en Administrateur.'),
                    const Divider(),
                    _buildFaqItem('Comment suspendre une boutique ?', 'Pour l\'instant, suspendez l\'utilisateur propriétaire de la boutique depuis la section Utilisateurs.'),
                    const Divider(),
                    _buildFaqItem('Où voir les rapports financiers ?', 'Les rapports détaillés seront disponibles dans une prochaine mise à jour. En attendant, consultez l\'onglet Transactions.'),
                  ],
                ),
              ),
            ),
            if (isDesktop) const SizedBox(width: 24),
            if (isDesktop)
              Expanded(
                flex: 1,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.contact_support_rounded, size: 40, color: Color(0xFFFF9800)),
                      const SizedBox(height: 16),
                      const Text('Besoin d\'aide supplémentaire ?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFE65100))),
                      const SizedBox(height: 8),
                      const Text('Contactez l\'équipe technique de GoDeliver pour toute urgence serveur ou bug bloquant.', style: TextStyle(fontSize: 13, color: Color(0xFFF57C00))),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.mail_outline_rounded, size: 18),
                        label: const Text('Contacter Dev'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF9800),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildFaqItem(String question, String answer) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(question, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF374151))),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: Text(answer, style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280), height: 1.5)),
          ),
        ],
      ),
    );
  }
}
