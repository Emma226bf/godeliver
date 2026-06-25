import 'package:flutter/material.dart';
import '../chat_screen.dart';
import '../../services/supabase_service.dart';

class MessagerielivreurScreen extends StatefulWidget {
  const MessagerielivreurScreen({super.key});

  @override
  State<MessagerielivreurScreen> createState() =>
      _MessagerielivreurScreenState();
}

class _MessagerielivreurScreenState extends State<MessagerielivreurScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _blue = Color(0xFF2979FF);
  static const _teal = Color(0xFF00BFA5);
  static const _purple = Color(0xFF7C4DFF);

  Future<List<Map<String, dynamic>>>? _convFuture;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _loadConversations();
  }

  void _loadConversations() {
    setState(() {
      _convFuture = SupabaseService.fetchConversations();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _normalizeRole(String role) {
    final r = role.toLowerCase().trim();
    if (r.contains('livreur')) return 'Livreur';
    if (r.contains('vendeur') || r.contains('client_vendeur')) return 'Vendeur';
    if (r.contains('acheteur') || r.contains('client')) return 'Acheteur';
    if (r.contains('admin')) return 'Admin';
    return 'Utilisateur';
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
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Messagerie',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              'Livreur',
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadConversations,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          tabs: const [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.support_agent, size: 16),
                  SizedBox(width: 5),
                  Text('Support'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.person, size: 16),
                  SizedBox(width: 5),
                  Text('Acheteurs'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.store_rounded, size: 16),
                  SizedBox(width: 5),
                  Text('Vendeurs'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _convFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _blue),
            );
          }

          final allConvs = snapshot.data ?? [];

          final adminConvs = allConvs.where((c) => c['isAdmin'] == true).toList();
          final acheteurConvs = allConvs.where((c) {
            final role = _normalizeRole(c['otherRole']?.toString() ?? '');
            return role == 'Acheteur';
          }).toList();
          final vendeurConvs = allConvs.where((c) {
            final role = _normalizeRole(c['otherRole']?.toString() ?? '');
            return role == 'Vendeur';
          }).toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _buildSupportTab(adminConvs),
              _buildContactsTab(acheteurConvs, 'Acheteurs', Icons.person, _blue),
              _buildContactsTab(vendeurConvs, 'Vendeurs', Icons.store_rounded, _teal),
            ],
          );
        },
      ),
      floatingActionButton: _tabController.index != 0
          ? FloatingActionButton.extended(
              onPressed: () => _showNewConversationDialog(),
              backgroundColor: _tabController.index == 1 ? _blue : _teal,
              icon: const Icon(Icons.edit, color: Colors.white),
              label: const Text(
                'Nouveau',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            )
          : null,
    );
  }

  // ─── Onglet Support (Admin) ───
  Widget _buildSupportTab(List<Map<String, dynamic>> adminConvs) {
    return RefreshIndicator(
      onRefresh: () async => _loadConversations(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Carte Support GoDeliver (toujours visible)
          _buildSupportCard(adminConvs),
          const SizedBox(height: 12),
          // Informations
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _purple.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _purple.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: _purple, size: 20),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Le Support GoDeliver répond généralement sous 24h. '
                    'Pour les urgences, utilisez le numéro d\'assistance.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF555555), height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportCard(List<Map<String, dynamic>> adminConvs) {
    final hasConv = adminConvs.isNotEmpty;
    final lastMsg = hasConv ? adminConvs.first['lastMessage'] ?? '' : null;
    final unread = hasConv ? (adminConvs.first['unreadCount'] as int? ?? 0) : 0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const ChatScreen(
              nomInterlocuteur: 'Support GoDeliver',
              interlocuteurDisponible: true,
              isSupportChat: true,
              roleInterlocuteur: 'Admin',
            ),
          ),
        ).then((_) => _loadConversations());
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_purple, Color(0xFF9C27B0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _purple.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              child: const Icon(
                Icons.support_agent,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Support GoDeliver',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    lastMsg ?? 'Contacter l\'assistance',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (unread > 0)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$unread',
                  style: TextStyle(
                    color: _purple,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white70,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // ─── Onglet Contacts (Acheteurs / Vendeurs) ───
  Widget _buildContactsTab(
    List<Map<String, dynamic>> convs,
    String label,
    IconData icon,
    Color color,
  ) {
    return RefreshIndicator(
      onRefresh: () async => _loadConversations(),
      child: convs.isEmpty
          ? _buildEmptyState(label, icon, color)
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: convs.length,
              itemBuilder: (context, index) =>
                  _buildContactTile(convs[index], color),
            ),
    );
  }

  Widget _buildEmptyState(String label, IconData icon, Color color) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 40, color: color.withValues(alpha: 0.5)),
          ),
          const SizedBox(height: 16),
          Text(
            'Aucune conversation',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Commencez une conversation avec un $label',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }

  Widget _buildContactTile(Map<String, dynamic> conv, Color color) {
    final unread = (conv['unreadCount'] as int? ?? 0);
    final hasUnread = unread > 0;
    final role = _normalizeRole(conv['otherRole']?.toString() ?? '');

    // Formater le temps
    String timeLabel = '';
    if (conv['lastTime'] != null && conv['lastTime'].toString().isNotEmpty) {
      final dt = DateTime.tryParse(conv['lastTime'] ?? '');
      if (dt != null) {
        final now = DateTime.now();
        final diff = now.difference(dt);
        if (diff.inDays == 0) {
          timeLabel =
              '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
        } else if (diff.inDays == 1) {
          timeLabel = 'Hier';
        } else {
          timeLabel = 'il y a ${diff.inDays}j';
        }
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: hasUnread
            ? Border.all(color: color.withValues(alpha: 0.3), width: 1)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                nomInterlocuteur: conv['otherName'] ?? 'Inconnu',
                interlocuteurDisponible: false,
                interlocuteurId: conv['otherId'],
                roleInterlocuteur: conv['otherRole'],
              ),
            ),
          ).then((_) => _loadConversations());
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Avatar
              Stack(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          color.withValues(alpha: 0.15),
                          color.withValues(alpha: 0.05),
                        ],
                      ),
                      border: Border.all(
                        color: color.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      role == 'Vendeur'
                          ? Icons.store_rounded
                          : Icons.person,
                      color: color,
                      size: 26,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conv['otherName'] ?? 'Inconnu',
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
                          timeLabel,
                          style: TextStyle(
                            fontSize: 11,
                            color: hasUnread ? color : Colors.grey.shade400,
                            fontWeight: hasUnread
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        role,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conv['lastMessage'] ?? '',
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
                              color: color,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '$unread',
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

  // ─── Dialog nouvelle conversation ───
  void _showNewConversationDialog() {
    final isAcheteur = _tabController.index == 1;
    final roleToFetch =
        isAcheteur ? 'client' : 'client_vendeur'; // adapter selon la DB
    final color = isAcheteur ? _blue : _teal;
    final label = isAcheteur ? 'acheteur' : 'vendeur';

    showDialog(
      context: context,
      builder: (context) => _NewConversationDialog(
        color: color,
        label: label,
        roleToFetch: roleToFetch,
        onStartChat: (userId, userName, userRole) {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                nomInterlocuteur: userName,
                interlocuteurDisponible: false,
                interlocuteurId: userId,
                roleInterlocuteur: userRole,
              ),
            ),
          ).then((_) => _loadConversations());
        },
      ),
    );
  }
}

// ─── Dialog pour démarrer une nouvelle conversation ───
class _NewConversationDialog extends StatefulWidget {
  final Color color;
  final String label;
  final String roleToFetch;
  final void Function(String userId, String userName, String userRole) onStartChat;

  const _NewConversationDialog({
    required this.color,
    required this.label,
    required this.roleToFetch,
    required this.onStartChat,
  });

  @override
  State<_NewConversationDialog> createState() => _NewConversationDialogState();
}

class _NewConversationDialogState extends State<_NewConversationDialog> {
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  void _loadUsers() async {
    try {
      final results = await SupabaseService.fetchUsersByRole(widget.roleToFetch);
      if (mounted) setState(() { _users = results; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _users.where((u) {
      final nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'
          .toLowerCase();
      return _search.isEmpty || nom.contains(_search.toLowerCase());
    }).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        height: 420,
        width: 360,
        child: Column(
          children: [
            // En-tête
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_add, color: Colors.white),
                  const SizedBox(width: 10),
                  Text(
                    'Choisir un ${widget.label}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            // Recherche
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: InputDecoration(
                  hintText: 'Rechercher...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10,
                  ),
                ),
              ),
            ),
            // Liste
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                      ? Center(
                          child: Text(
                            'Aucun ${widget.label} trouvé',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final user = filtered[index];
                            final nom =
                                '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'
                                    .trim();
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    widget.color.withValues(alpha: 0.15),
                                child: Text(
                                  nom.isNotEmpty ? nom[0].toUpperCase() : '?',
                                  style: TextStyle(
                                    color: widget.color,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              title: Text(nom.isEmpty ? 'Inconnu' : nom,
                                  style: const TextStyle(fontSize: 14)),
                              subtitle: Text(
                                user['email'] ?? '',
                                style: const TextStyle(fontSize: 12),
                              ),
                              onTap: () => widget.onStartChat(
                                user['id'],
                                nom.isEmpty ? 'Inconnu' : nom,
                                user['role'] ?? widget.label,
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
