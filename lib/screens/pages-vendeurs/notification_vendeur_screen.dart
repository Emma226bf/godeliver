import 'package:flutter/material.dart';
import '../../widgets/empty_notifications_widget.dart';
import '../../widgets/notification_tile.dart';
import '../pages-vendeurs/chat_screen.dart';

class NotificationVendeurScreen extends StatelessWidget {
  const NotificationVendeurScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Liste de conversations fictives pour le vendeur
    final List<Map<String, dynamic>> chats = [
      {
        'name': 'Madi Lingani',
        'lastMessage': 'Bonjour ! Je suis en route pour récupérer votre colis.',
        'time': '10:32',
        'isOnline': true,
        'unreadCount': 2,
      },
      {
        'name': 'Aminata Ouédraogo',
        'lastMessage': 'Est-ce que le Faso Danfani est disponible ?',
        'time': 'Hier',
        'isOnline': false,
        'unreadCount': 0,
      },
      {
        'name': 'Issouf Traoré',
        'lastMessage': 'Le paiement a été effectué.',
        'time': 'il y a 2j',
        'isOnline': true,
        'unreadCount': 0,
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
                        'MESSAGES',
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
                child: chats.isEmpty
                    ? const EmptyNotificationsWidget()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: chats.length,
                        physics: const BouncingScrollPhysics(),
                        itemBuilder: (context, index) {
                          final chat = chats[index];
                          return _buildChatTile(context, chat);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatTile(BuildContext context, Map<String, dynamic> chat) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                nomInterlocuteur: chat['name'],
                interlocuteurDisponible: chat['isOnline'],
              ),
            ),
          );
        },
        contentPadding: const EdgeInsets.all(12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: Stack(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2196F3).withOpacity(0.1),
              ),
              child: const Icon(Icons.person, color: Color(0xFF2196F3), size: 30),
            ),
            if (chat['isOnline'])
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFF43A047),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              chat['name'],
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Color(0xFF1A1A2E),
              ),
            ),
            Text(
              chat['time'],
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.withOpacity(0.7),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  chat['lastMessage'],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: chat['unreadCount'] > 0 
                        ? const Color(0xFF1A1A2E) 
                        : Colors.grey.withOpacity(0.8),
                    fontWeight: chat['unreadCount'] > 0 
                        ? FontWeight.w600 
                        : FontWeight.normal,
                  ),
                ),
              ),
              if (chat['unreadCount'] > 0)
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color(0xFF2196F3),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${chat['unreadCount']}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
