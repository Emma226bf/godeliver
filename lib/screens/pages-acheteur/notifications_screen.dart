import 'package:flutter/material.dart';
import '../../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color _primary = Color(0xFF2196F3);
  static const Color _surface = Color(0xFFF4F7FB);

  // Notifications simulées (remplacées par Firebase plus tard)
  final List<Map<String, dynamic>> _notifications = [
    {
      'titre': 'Nouvelle livraison disponible',
      'corps': 'Une commande à 2.3 km de vous — 1 500 FCFA',
      'icone': Icons.delivery_dining,
      'couleur': Color(0xFF2196F3),
      'temps': 'Il y a 2 min',
      'lue': false,
    },
    {
      'titre': 'Commande confirmée',
      'corps': 'Votre commande #4821 a été acceptée par le livreur',
      'icone': Icons.check_circle_outline,
      'couleur': Color(0xFF00C853),
      'temps': 'Il y a 15 min',
      'lue': false,
    },
    {
      'titre': 'Livreur en route',
      'corps': 'Konaté I. est en route — arrivée dans 8 min',
      'icone': Icons.directions_bike,
      'couleur': Color(0xFF00BFA5),
      'temps': 'Il y a 1 heure',
      'lue': true,
    },
    {
      'titre': 'Livraison effectuée',
      'corps': 'Votre commande #4820 a été livrée avec succès',
      'icone': Icons.home_outlined,
      'couleur': Color(0xFF00C853),
      'temps': 'Hier, 14h30',
      'lue': true,
    },
    {
      'titre': 'Nouveau message',
      'corps': 'Traoré F. : "Je suis devant votre porte"',
      'icone': Icons.chat_bubble_outline,
      'couleur': Color(0xFF9C27B0),
      'temps': 'Hier, 13h15',
      'lue': true,
    },
    {
      'titre': 'Promotion disponible',
      'corps': '-20% sur le Faso Danfani — offre limitée !',
      'icone': Icons.local_offer_outlined,
      'couleur': Color(0xFFFF6F00),
      'temps': 'Il y a 2 jours',
      'lue': true,
    },
  ];

  int get _nonLues =>
      _notifications.where((n) => n['lue'] == false).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Notifications',
                style: TextStyle(
                    color: Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            if (_nonLues > 0)
              Text('$_nonLues non lue${_nonLues > 1 ? 's' : ''}',
                  style: const TextStyle(
                      color: Color(0xFF2196F3), fontSize: 12)),
          ],
        ),
        actions: [
          // Bouton tout marquer comme lu
          TextButton(
            onPressed: () {
              setState(() {
                for (var n in _notifications) {
                  n['lue'] = true;
                }
              });
            },
            child: const Text('Tout lire',
                style: TextStyle(color: _primary, fontSize: 13)),
          ),
          // Bouton test notification
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined,
                color: _primary),
            tooltip: 'Tester une notification',
            onPressed: _testerNotification,
          ),
        ],
      ),
      body: _notifications.isEmpty
          ? _buildVide()
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _notifications.length,
              itemBuilder: (_, i) => _buildCarteNotification(i),
            ),
    );
  }

  // ─── Carte notification ───────────────────────────────────────
  Widget _buildCarteNotification(int index) {
    final n = _notifications[index];
    final lue = n['lue'] as bool;

    return Dismissible(
      key: Key('notif_$index'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 24),
      ),
      onDismissed: (_) {
        setState(() => _notifications.removeAt(index));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Notification supprimée'),
            backgroundColor: Colors.grey[700],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
            duration: const Duration(seconds: 2),
          ),
        );
      },
      child: GestureDetector(
        onTap: () => setState(() => n['lue'] = true),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: lue ? Colors.white : const Color(0xFFE8F4FD),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: lue
                  ? Colors.grey.shade200
                  : const Color(0xFF2196F3).withOpacity(0.3),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icône
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: (n['couleur'] as Color).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  n['icone'] as IconData,
                  color: n['couleur'] as Color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              // Contenu
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            n['titre'] as String,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: lue
                                  ? FontWeight.normal
                                  : FontWeight.bold,
                              color: Colors.black87,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!lue)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF2196F3),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n['corps'] as String,
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey[600]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      n['temps'] as String,
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[400]),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── État vide ────────────────────────────────────────────────
  Widget _buildVide() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none_outlined,
              size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text('Aucune notification',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[500])),
          const SizedBox(height: 8),
          Text('Vous êtes à jour !',
              style: TextStyle(fontSize: 13, color: Colors.grey[400])),
        ],
      ),
    );
  }

  // ─── Test notification locale ─────────────────────────────────
  Future<void> _testerNotification() async {
    await NotificationService().envoyerNotificationTest(
      titre: 'Nouvelle livraison 🛵',
      corps: 'Une commande à 1.5 km — 2 000 FCFA disponible !',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Notification de test envoyée !'),
          backgroundColor: const Color(0xFF00C853),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }
}
