import 'package:flutter/material.dart';
import '../../widgets/empty_notifications_widget.dart';
import '../../widgets/notification_tile.dart';

class NotificationLivreurScreen extends StatelessWidget {
  const NotificationLivreurScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Liste de notifications fictives pour le livreur
    final List<Map<String, dynamic>> notifications = [
      {
        'title': 'Nouvelle livraison disponible !',
        'description': 'Un colis attend d\'être récupéré au Secteur 15. Gain estimé : 2 500 FCFA.',
        'time': 'Maintenant',
        'icon': Icons.delivery_dining_rounded,
        'color': const Color(0xFF2196F3),
      },
      {
        'title': 'Vérification requise',
        'description': 'Veuillez vérifier les informations de votre compte pour continuer à recevoir des demandes.',
        'time': 'il y a 2h',
        'icon': Icons.verified_user_outlined,
        'color': Colors.redAccent,
      },
      {
        'title': 'Félicitations !',
        'description': 'Vous avez complété 10 livraisons cette semaine. Continuez comme ça !',
        'time': 'Hier',
        'icon': Icons.emoji_events_outlined,
        'color': const Color(0xFF00BFA5),
      },
    ];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFEDF6FB),
              Color(0xFFE8F5F0),
              Color(0xFFF7FBFF),
              Color(0xFFEAF7F0),
            ],
            stops: [0.0, 0.35, 0.65, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Custom AppBar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1A1A2E)),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        'NOTIFICATIONS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A2E),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48), // Pour équilibrer le bouton retour
                  ],
                ),
              ),

              // Content
              Expanded(
                child: notifications.isEmpty
                    ? const EmptyNotificationsWidget()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: notifications.length,
                        physics: const BouncingScrollPhysics(),
                        itemBuilder: (context, index) {
                          final notif = notifications[index];
                          return NotificationTile(
                            title: notif['title'],
                            description: notif['description'],
                            time: notif['time'],
                            icon: notif['icon'],
                            iconColor: notif['color'],
                            onTap: () {},
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
