import 'package:flutter/material.dart';
import '../chat_screen.dart';
import 'commandes_vendeur_screen.dart';

class MessagerieVendeurScreen extends StatefulWidget {
  const MessagerieVendeurScreen({super.key});

  @override
  State<MessagerieVendeurScreen> createState() =>
      _MessagerieVendeurScreenState();
}

class _MessagerieVendeurScreenState extends State<MessagerieVendeurScreen> {

  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);

  final List<Map<String, dynamic>> _chats = [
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
    {
      'name': 'Fatimata Kaboré',
      'lastMessage': 'Merci, j\'ai bien reçu ma commande !',
      'time': 'il y a 3j',
      'isOnline': false,
      'unreadCount': 1,
    },
  ];

  // Commandes intégrées
  final List<CommandeVendeur> _commandes = [
    CommandeVendeur(
      id: 'CMD-001',
      nomAcheteur: 'Aminata Ouédraogo',
      produit: 'Faso Danfani × 2m',
      quantite: 1,
      montantTotal: 9000,
      heure: '10:32',
      date: "Aujourd'hui",
    ),
    CommandeVendeur(
      id: 'CMD-002',
      nomAcheteur: 'Boureima Sawadogo',
      produit: 'Robe en laine',
      quantite: 2,
      montantTotal: 6000,
      heure: '09:15',
      date: "Aujourd'hui",
    ),
    CommandeVendeur(
      id: 'CMD-003',
      nomAcheteur: 'Fatimata Kaboré',
      produit: 'Foutou banane × 3',
      quantite: 3,
      montantTotal: 6000,
      heure: '08:45',
      date: "Aujourd'hui",
    ),
    CommandeVendeur(
      id: 'CMD-004',
      nomAcheteur: 'Issouf Traoré',
      produit: 'Fauteuil 3 places',
      quantite: 1,
      montantTotal: 90000,
      heure: '14:30',
      date: "Hier",
      statut: 'acceptee',
    ),
  ];

  int get _pendingOrders =>
      _commandes.where((c) => c.statut == 'en_attente').length;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalUnread = _chats.fold<int>(
      0,
      (sum, c) => sum + (c['unreadCount'] as int),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        backgroundColor: _blue,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Messagerie',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: _buildMessagesTab(),
    );
  }

  // ─── Onglet Messages ──────────────────────────────────────────────────────
  Widget _buildMessagesTab() {
    if (_chats.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 64,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 12),
            Text(
              'Aucun message',
              style: TextStyle(fontSize: 15, color: Colors.grey.shade400),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _chats.length,
      physics: const BouncingScrollPhysics(),
      itemBuilder: (context, index) => _buildChatTile(_chats[index]),
    );
  }

  Widget _buildChatTile(Map<String, dynamic> chat) {
    final hasUnread = (chat['unreadCount'] as int) > 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: hasUnread
            ? Border.all(color: _blue.withValues(alpha: 0.2))
            : null,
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Stack(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    _blue.withValues(alpha: 0.15),
                    _teal.withValues(alpha: 0.15),
                  ],
                ),
              ),
              child: const Icon(Icons.person, color: _blue, size: 28),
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
              style: TextStyle(
                fontWeight: hasUnread ? FontWeight.bold : FontWeight.w600,
                fontSize: 14,
                color: const Color(0xFF1A1A2E),
              ),
            ),
            Text(
              chat['time'],
              style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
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
                    fontSize: 12,
                    color: hasUnread
                        ? const Color(0xFF1A1A2E)
                        : Colors.grey.shade500,
                    fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
              if (hasUnread)
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(
                    color: _blue,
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
