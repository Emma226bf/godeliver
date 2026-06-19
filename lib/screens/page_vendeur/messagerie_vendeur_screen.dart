import 'package:flutter/material.dart';
import '../chat_screen.dart';
import 'commandes_vendeur_screen.dart';

class MessagerieVendeurScreen extends StatefulWidget {
  const MessagerieVendeurScreen({super.key});

  @override
  State<MessagerieVendeurScreen> createState() =>
      _MessagerieVendeurScreenState();
}

class _MessagerieVendeurScreenState extends State<MessagerieVendeurScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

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
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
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
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  const SizedBox(width: 6),
                  const Text('Messages'),
                  const SizedBox(width: 4),
                  if (totalUnread > 0)
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$totalUnread',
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
                  const Icon(Icons.receipt_long_rounded, size: 16),
                  const SizedBox(width: 6),
                  const Text('Commandes'),
                  const SizedBox(width: 4),
                  if (_pendingOrders > 0)
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.orange,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$_pendingOrders',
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
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildMessagesTab(), _buildCommandesTab()],
      ),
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

  // ─── Onglet Commandes ─────────────────────────────────────────────────────
  Widget _buildCommandesTab() {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              labelColor: _blue,
              unselectedLabelColor: Colors.grey,
              indicatorColor: _blue,
              labelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              tabs: [
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('En attente'),
                      const SizedBox(width: 4),
                      if (_pendingOrders > 0)
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Colors.orange,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$_pendingOrders',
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
                const Tab(text: 'Acceptées'),
                const Tab(text: 'Refusées'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildListeCommandes(
                  _commandes.where((c) => c.statut == 'en_attente').toList(),
                  showActions: true,
                ),
                _buildListeCommandes(
                  _commandes.where((c) => c.statut == 'acceptee').toList(),
                ),
                _buildListeCommandes(
                  _commandes.where((c) => c.statut == 'refusee').toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListeCommandes(
    List<CommandeVendeur> liste, {
    bool showActions = false,
  }) {
    if (liste.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_rounded, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'Aucune commande ici',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: liste.length,
      itemBuilder: (_, i) =>
          _buildCarteCommande(liste[i], showActions: showActions),
    );
  }

  Widget _buildCarteCommande(CommandeVendeur cmd, {bool showActions = false}) {
    final isAcceptee = cmd.statut == 'acceptee';
    final isRefusee = cmd.statut == 'refusee';
    final couleur = isAcceptee
        ? const Color(0xFF43A047)
        : isRefusee
        ? Colors.red
        : Colors.orange;
    final label = isAcceptee
        ? 'Acceptée'
        : isRefusee
        ? 'Refusée'
        : 'En attente';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(color: couleur.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: couleur.withValues(alpha: 0.07),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Text(
                  cmd.id,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: couleur.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: couleur,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _blue.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: _blue,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cmd.nomAcheteur,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Color(0xFF1A1A2E),
                            ),
                          ),
                          Text(
                            '${cmd.date} à ${cmd.heure}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${cmd.montantTotal} FCFA',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      size: 14,
                      color: _teal,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        cmd.produit,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                    ),
                    Text(
                      'Qté : ${cmd.quantite}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
                if (showActions) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _refuserCommande(cmd),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                          child: const Text(
                            'Refuser',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _accepterCommande(cmd),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF43A047),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Accepter',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _accepterCommande(CommandeVendeur cmd) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Accepter la commande ?',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        content: Text(
          'Confirmer l\'acceptation de la commande ${cmd.id} de ${cmd.nomAcheteur} ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Annuler',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF43A047),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              setState(() => cmd.statut = 'acceptee');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Commande ${cmd.id} acceptée ! 🎉'),
                  backgroundColor: const Color(0xFF43A047),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
            child: const Text(
              'Accepter',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _refuserCommande(CommandeVendeur cmd) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Refuser la commande ?',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        content: Text(
          'Confirmer le refus de la commande ${cmd.id} de ${cmd.nomAcheteur} ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Annuler',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              setState(() => cmd.statut = 'refusee');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Commande ${cmd.id} refusée.'),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
            child: const Text(
              'Refuser',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
