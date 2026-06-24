import 'package:flutter/material.dart';
import '../chat_screen.dart';

class MessagerieAcheteurScreen extends StatefulWidget {
  const MessagerieAcheteurScreen({super.key});

  @override
  State<MessagerieAcheteurScreen> createState() =>
      _MessagerieAcheteurScreenState();
}

class _MessagerieAcheteurScreenState extends State<MessagerieAcheteurScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _blue = Color(0xFF2979FF);
  static const _teal = Color(0xFF00BFA5);
  static const _orange = Color(0xFFFF6D00);

  // Conversations avec les livreurs
  final List<Map<String, dynamic>> _livreurs = [
    {
      'name': 'Mamadou Koné',
      'role': 'Livreur',
      'lastMessage': 'Je suis en route, j\'arrive dans 5 min !',
      'time': '14:32',
      'isOnline': true,
      'unreadCount': 2,
      'icon': Icons.delivery_dining,
      'color': _blue,
      'commande': 'CMD-001',
    },
    {
      'name': 'Issouf Traoré',
      'role': 'Livreur',
      'lastMessage': 'Votre colis a bien été récupéré.',
      'time': 'Hier',
      'isOnline': false,
      'unreadCount': 0,
      'icon': Icons.delivery_dining,
      'color': _blue,
      'commande': 'CMD-003',
    },
  ];

  // Conversations avec les vendeurs
  final List<Map<String, dynamic>> _vendeurs = [
    {
      'name': 'Boutique Sahel',
      'role': 'Vendeur',
      'lastMessage': 'Votre commande est prête pour la livraison.',
      'time': '13:10',
      'isOnline': true,
      'unreadCount': 1,
      'icon': Icons.store_rounded,
      'color': _teal,
      'commande': 'CMD-001',
    },
    {
      'name': 'Mode Africaine',
      'role': 'Vendeur',
      'lastMessage': 'Merci pour votre commande !',
      'time': 'il y a 2j',
      'isOnline': false,
      'unreadCount': 0,
      'icon': Icons.store_rounded,
      'color': _teal,
      'commande': 'CMD-002',
    },
    {
      'name': 'Artisanat BF',
      'role': 'Vendeur',
      'lastMessage': 'Le produit est disponible en stock.',
      'time': 'il y a 3j',
      'isOnline': true,
      'unreadCount': 0,
      'icon': Icons.storefront_rounded,
      'color': _teal,
      'commande': 'CMD-004',
    },
  ];

  // Conversations de groupe (Commandes)
  final List<Map<String, dynamic>> _groupes = [
    {
      'name': 'Commande CMD-001',
      'role': 'Groupe (Vendeur + Livreur)',
      'lastMessage': 'Je suis en route pour récupérer votre colis.',
      'time': '14:32',
      'isOnline': true,
      'unreadCount': 0,
      'icon': Icons.group_rounded,
      'color': Colors.purple,
      'commande': 'CMD-001',
      'interlocuteurs': [
        Interlocuteur(id: '01', nom: 'Mamadou Koné', role: 'Livreur'),
        Interlocuteur(id: '02', nom: 'Boutique Sahel', role: 'Vendeur'),
      ],
    },
  ];

  int get _totalNonLu => [
    ..._livreurs,
    ..._vendeurs,
  ].fold<int>(0, (sum, c) => sum + (c['unreadCount'] as int));

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Messagerie',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            if (_totalNonLu > 0)
              Text(
                '$_totalNonLu message${_totalNonLu > 1 ? 's' : ''} non lu${_totalNonLu > 1 ? 's' : ''}',
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.delivery_dining, size: 18),
                  const SizedBox(width: 6),
                  const Text('Livreurs'),
                  const SizedBox(width: 4),
                  if (_livreurs.any((c) => c['unreadCount'] > 0))
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${_livreurs.fold<int>(0, (s, c) => s + (c['unreadCount'] as int))}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.store_rounded, size: 18),
                  const SizedBox(width: 6),
                  const Text('Vendeurs'),
                  const SizedBox(width: 4),
                  if (_vendeurs.any((c) => c['unreadCount'] > 0))
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.orange,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${_vendeurs.fold<int>(0, (s, c) => s + (c['unreadCount'] as int))}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.group_rounded, size: 18),
                  const SizedBox(width: 6),
                  const Text('Groupes'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildListe(_livreurs),
          _buildListe(_vendeurs),
          _buildListe(_groupes),
        ],
      ),
    );
  }

  Widget _buildListe(List<Map<String, dynamic>> contacts) {
    if (contacts.isEmpty) {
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
              'Aucune conversation',
              style: TextStyle(fontSize: 15, color: Colors.grey.shade400),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      itemCount: contacts.length,
      itemBuilder: (context, index) => _buildContactTile(contacts[index]),
    );
  }

  Widget _buildContactTile(Map<String, dynamic> contact) {
    final hasUnread = (contact['unreadCount'] as int) > 0;
    final Color roleColor = contact['color'] as Color;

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
            ? Border.all(color: roleColor.withValues(alpha: 0.3))
            : null,
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                nomInterlocuteur: contact['name'],
                interlocuteurDisponible: contact['isOnline'],
                groupeInterlocuteurs:
                    contact['interlocuteurs'], // Utilisé si c'est un groupe
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Avatar avec badge en ligne
              Stack(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          roleColor.withValues(alpha: 0.15),
                          roleColor.withValues(alpha: 0.05),
                        ],
                      ),
                      border: Border.all(
                        color: roleColor.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      contact['icon'] as IconData,
                      color: roleColor,
                      size: 26,
                    ),
                  ),
                  if (contact['isOnline'])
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
              const SizedBox(width: 12),
              // Infos
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            contact['name'],
                            style: TextStyle(
                              fontWeight: hasUnread
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                              fontSize: 14,
                              color: const Color(0xFF1A1A2E),
                            ),
                          ),
                        ),
                        Text(
                          contact['time'],
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    // Badge rôle
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: roleColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            contact['role'],
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: roleColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (contact['commande'] != null)
                          Text(
                            '• ${contact['commande']}',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade500,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            contact['lastMessage'],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: hasUnread
                                  ? const Color(0xFF1A1A2E)
                                  : Colors.grey.shade500,
                              fontWeight: hasUnread
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        if (hasUnread)
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: roleColor,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${contact['unreadCount']}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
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
}
