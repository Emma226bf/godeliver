part of '../admin_dashboard_screen.dart';

extension _AdminMessagesTab on _AdminDashboardScreenState {

  // Group support messages by client user ID
  List<Map<String, dynamic>> _groupSupportConversations(List<Map<String, dynamic>> rawMessages) {
    final Map<String, List<Map<String, dynamic>>> groups = {};
    
    // Group all messages by client user ID
    for (final msg in rawMessages) {
      final senderId = msg['sender_id']?.toString() ?? '';
      final receiverId = msg['receiver_id']?.toString() ?? '';
      final role = msg['role']?.toString() ?? '';
      
      if (receiverId.isEmpty) {
        // Message from user to support
        groups.putIfAbsent(senderId, () => []).add(msg);
      } else if (role == 'Admin') {
        // Reply from admin to user
        groups.putIfAbsent(receiverId, () => []).add(msg);
      }
    }
    
    final List<Map<String, dynamic>> conversations = [];
    
    groups.forEach((userId, msgs) {
      // msgs is already sorted descending (rawMessages is descending)
      final lastMsg = msgs.first;
      
      // Find client profile details from the messages in this group where the client was the sender
      String clientName = 'Utilisateur';
      String clientRole = 'Acheteur';
      String clientEmail = 'Non renseigné';
      
      try {
        final infoMsg = msgs.firstWhere((m) => m['receiver_id'] == null || m['receiver_id'].toString().isEmpty);
        clientName = infoMsg['Nom'] ?? 'Utilisateur';
        clientRole = infoMsg['role'] ?? 'Acheteur';
        clientEmail = infoMsg['email'] ?? 'Non renseigné';
      } catch (_) {
        clientName = lastMsg['Nom'] ?? 'Utilisateur';
        clientRole = lastMsg['role'] ?? 'Acheteur';
        clientEmail = lastMsg['email'] ?? 'Non renseigné';
      }
      
      // Count unread messages (received from client that are not read)
      final unreadCount = msgs.where((m) =>
        (m['receiver_id'] == null || m['receiver_id'].toString().isEmpty) &&
        m['isRead'] == false
      ).length;
      
      conversations.add({
        'userId': userId,
        'Nom': clientName,
        'role': clientRole,
        'email': clientEmail,
        'lastMessage': lastMsg['Message Complet'] ?? '',
        'Heure': lastMsg['Heure'] ?? '',
        'date': lastMsg['date'] ?? '',
        'avatarColor': lastMsg['avatarColor'] ?? const Color(0xFF1A9CD8),
        'isRead': unreadCount == 0,
        'unreadCount': unreadCount,
        'isInitials': true,
        'Sujet': lastMsg['Sujet'] ?? 'Message Support',
        'Extrait': lastMsg['Extrait'] ?? '',
        'Message Complet': lastMsg['Message Complet'] ?? '',
      });
    });
    
    return conversations;
  }

  Widget _buildMessagesView() {
    _messagesFuture ??= _fetchMessagesSafely();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _messagesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          );
        }
        
        final rawMessages = snapshot.data ?? [];
        final conversations = _groupSupportConversations(rawMessages);

        final filteredBySearch = _messageSearchQuery.isEmpty
            ? conversations
            : conversations
                  .where(
                    (c) =>
                        c['Nom'].toString().toLowerCase().contains(
                          _messageSearchQuery.toLowerCase(),
                        ) ||
                        c['email'].toString().toLowerCase().contains(
                          _messageSearchQuery.toLowerCase(),
                        ),
                  )
                  .toList();

        final filteredConvs = _messageRoleFilter == 'Tous'
            ? filteredBySearch
            : filteredBySearch
                  .where((c) => c['role'] == _messageRoleFilter)
                  .toList();

        // Safe indexing
        if (_selectedMessageIndex >= filteredConvs.length) {
          _selectedMessageIndex = 0;
        }

        final selectedConv = filteredConvs.isNotEmpty ? filteredConvs[_selectedMessageIndex] : null;

        return Container(
          height: 750,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10),
            ],
          ),
          child: Row(
            children: [
              // ─── PANE GAUCHE (Liste des conversations) ───
              Container(
                width: 350,
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: Color(0xFFE5E7EB))),
                ),
                child: Column(
                  children: [
                    // Filtres par Rôle
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['Tous', 'Acheteur', 'Vendeur', 'Livreur']
                              .map((role) {
                                final isSelected = _messageRoleFilter == role;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(role),
                                    selected: isSelected,
                                    onSelected: (val) {
                                      if (val) {
                                        _mutate(() {
                                          _messageRoleFilter = role;
                                          _selectedMessageIndex = 0;
                                        });
                                      }
                                    },
                                    selectedColor: const Color(
                                      0xFF2979FF,
                                    ).withValues(alpha: 0.15),
                                    labelStyle: TextStyle(
                                      color: isSelected
                                          ? const Color(0xFF2979FF)
                                          : Colors.grey.shade700,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                    showCheckmark: false,
                                  ),
                                );
                              })
                              .toList(),
                        ),
                      ),
                    ),
                    // Barre de recherche
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: TextField(
                          onChanged: (v) =>
                              _mutate(() => _messageSearchQuery = v),
                          decoration: const InputDecoration(
                            icon: Icon(
                              Icons.search,
                              color: _greyText,
                              size: 20,
                            ),
                            hintText: 'Rechercher un support...',
                            border: InputBorder.none,
                            hintStyle: TextStyle(
                              color: _greyText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Liste des conversations
                    Expanded(
                      child: filteredConvs.isEmpty
                          ? Center(
                              child: Text(
                                'Aucun ticket de support',
                                style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                              ),
                            )
                          : ListView.separated(
                              itemCount: filteredConvs.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(height: 1, color: Color(0xFFF3F4F6)),
                              itemBuilder: (context, index) {
                                final conv = filteredConvs[index];
                                final isSelected = _selectedMessageIndex == index;
                                final unreadCount = conv['unreadCount'] as int? ?? 0;
                                final hasUnread = unreadCount > 0;

                                final bgColor = isSelected
                                    ? const Color(0xFFF0F4FF)
                                    : (hasUnread
                                        ? const Color(0xFFFAFAFA)
                                        : Colors.white);

                                return GestureDetector(
                                  onTap: () {
                                    _mutate(() {
                                      _selectedMessageIndex = index;
                                      conv['isRead'] = true;
                                      conv['unreadCount'] = 0;
                                    });
                                    // Marquer les messages comme lus dans Supabase
                                    SupabaseService.markConversationAsRead(conv['userId']);
                                  },
                                  child: Container(
                                    color: bgColor,
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: conv['avatarColor'],
                                          radius: 20,
                                          child: Text(
                                            conv['Nom'].toString().substring(0, 2).toUpperCase(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      conv['Nom'],
                                                      style: TextStyle(
                                                        fontWeight: hasUnread
                                                            ? FontWeight.bold
                                                            : FontWeight.w600,
                                                        fontSize: 13.5,
                                                        color: _darkText,
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: conv['role'] == 'Livreur'
                                                          ? const Color(0xFFE0F2FE)
                                                          : conv['role'] == 'Vendeur'
                                                          ? const Color(0xFFFEF3C7)
                                                          : const Color(0xFFECFCCB),
                                                      borderRadius:
                                                          BorderRadius.circular(8),
                                                    ),
                                                    child: Text(
                                                      conv['role'] ?? '',
                                                      style: TextStyle(
                                                        fontSize: 8.5,
                                                        fontWeight: FontWeight.w600,
                                                        color:
                                                            conv['role'] == 'Livreur'
                                                            ? const Color(0xFF0369A1)
                                                            : conv['role'] == 'Vendeur'
                                                            ? const Color(0xFF92400E)
                                                            : const Color(0xFF4D7C0F),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    conv['Heure'],
                                                    style: TextStyle(
                                                      fontSize: 10.5,
                                                      color: hasUnread
                                                          ? const Color(0xFF2979FF)
                                                          : _greyText,
                                                      fontWeight: hasUnread
                                                          ? FontWeight.bold
                                                          : FontWeight.normal,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 5),
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      conv['lastMessage'],
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 11.5,
                                                        color: hasUnread
                                                            ? _darkText
                                                            : Colors.grey.shade500,
                                                        fontWeight: hasUnread
                                                            ? FontWeight.w500
                                                            : FontWeight.normal,
                                                      ),
                                                    ),
                                                  ),
                                                  if (hasUnread)
                                                    Container(
                                                      margin: const EdgeInsets.only(left: 6),
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: const Color(0xFF2979FF),
                                                        borderRadius: BorderRadius.circular(10),
                                                      ),
                                                      child: Text(
                                                        '$unreadCount',
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 9,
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
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),

              // ─── PANE DROIT (Détail de la conversation & Flux réel) ───
              Expanded(
                child: selectedConv == null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.chat_bubble_outline_rounded, size: 48, color: Colors.grey.shade300),
                            const SizedBox(height: 12),
                            Text(
                              'Sélectionnez une discussion de support',
                              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        children: [
                          // Header avec les infos de l'interlocuteur
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 16,
                            ),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: Color(0xFFF3F4F6)),
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: selectedConv['avatarColor'],
                                  radius: 20,
                                  child: Text(
                                    selectedConv['Nom'].toString().substring(0, 2).toUpperCase(),
                                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            selectedConv['Nom'],
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: _darkText,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: selectedConv['role'] == 'Livreur'
                                                  ? const Color(0xFFE0F2FE)
                                                  : selectedConv['role'] == 'Vendeur'
                                                  ? const Color(0xFFFEF3C7)
                                                  : const Color(0xFFECFCCB),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              selectedConv['role'] ?? '',
                                              style: TextStyle(
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.bold,
                                                color: selectedConv['role'] == 'Livreur'
                                                    ? const Color(0xFF0369A1)
                                                    : selectedConv['role'] == 'Vendeur'
                                                    ? const Color(0xFF92400E)
                                                    : const Color(0xFF4D7C0F),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        selectedConv['email'],
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: _greyText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Flux de messages en temps réel (StreamBuilder)
                          Expanded(
                            child: StreamBuilder<List<Map<String, dynamic>>>(
                              stream: SupabaseService.getMessagesStream(),
                              builder: (context, streamSnapshot) {
                                if (streamSnapshot.connectionState == ConnectionState.waiting) {
                                  return const Center(child: CircularProgressIndicator());
                                }

                                final rawMsgs = streamSnapshot.data ?? [];
                                final myId = SupabaseService.client.auth.currentUser?.id;
                                final clientUserId = selectedConv['userId'];

                                // Filtrer les messages pour cette conversation de support
                                var chatMessages = rawMsgs.where((m) {
                                  final sId = m['sender_id']?.toString() ?? '';
                                  final rId = m['receiver_id']?.toString() ?? '';
                                  
                                  final isFromUserToAdmin = (sId == clientUserId && rId.isEmpty);
                                  final isFromAdminToUser = (sId == myId && rId == clientUserId);
                                  
                                  return isFromUserToAdmin || isFromAdminToUser;
                                }).toList();

                                // Trier chronologiquement pour le reverse listview
                                chatMessages.sort((a, b) {
                                  final da = DateTime.tryParse(a['created_at'] ?? '') ?? DateTime(2000);
                                  final db = DateTime.tryParse(b['created_at'] ?? '') ?? DateTime(2000);
                                  return db.compareTo(da); // plus récent en premier pour reverse listview
                                });

                                if (chatMessages.isEmpty) {
                                  return Center(
                                    child: Text(
                                      'Aucun message',
                                      style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                                    ),
                                  );
                                }

                                return ListView.builder(
                                  reverse: true,
                                  padding: const EdgeInsets.all(24),
                                  itemCount: chatMessages.length,
                                  itemBuilder: (context, index) {
                                    final m = chatMessages[index];
                                    final bool estMoi = m['sender_id']?.toString() == myId;
                                    final content = m['content'] ?? '';
                                    final rawDate = DateTime.tryParse(m['created_at'] ?? '') ?? DateTime.now();
                                    final heure = '${rawDate.hour}:${rawDate.minute.toString().padLeft(2, '0')}';

                                    return Align(
                                      alignment: estMoi ? Alignment.centerRight : Alignment.centerLeft,
                                      child: Container(
                                        margin: const EdgeInsets.only(bottom: 10),
                                        constraints: BoxConstraints(
                                          maxWidth: MediaQuery.of(context).size.width * 0.4,
                                        ),
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                                        decoration: BoxDecoration(
                                          color: estMoi ? const Color(0xFF2979FF) : const Color(0xFFF3F4F6),
                                          borderRadius: BorderRadius.only(
                                            topLeft: const Radius.circular(16),
                                            topRight: const Radius.circular(16),
                                            bottomLeft: estMoi ? const Radius.circular(16) : const Radius.circular(4),
                                            bottomRight: estMoi ? const Radius.circular(4) : const Radius.circular(16),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: estMoi ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              content,
                                              style: TextStyle(
                                                color: estMoi ? Colors.white : const Color(0xFF1A1A2E),
                                                fontSize: 13.5,
                                                height: 1.4,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  heure,
                                                  style: TextStyle(
                                                    color: estMoi ? Colors.white60 : Colors.grey.shade500,
                                                    fontSize: 9.5,
                                                  ),
                                                ),
                                                if (estMoi) ...[
                                                  const SizedBox(width: 4),
                                                  Icon(
                                                    m['is_read'] == true ? Icons.done_all : Icons.done,
                                                    size: 12,
                                                    color: m['is_read'] == true ? Colors.white : Colors.white60,
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),

                          // Zone de saisie pour répondre
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                            decoration: const BoxDecoration(
                              border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF3F4F6),
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: TextField(
                                      controller: _adminReplyController,
                                      maxLines: null,
                                      style: const TextStyle(fontSize: 13.5),
                                      decoration: const InputDecoration(
                                        hintText: 'Tapez votre réponse...',
                                        hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                GestureDetector(
                                  onTap: () => _sendAdminReply(selectedConv['userId']),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF2979FF),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.send_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _sendAdminReply(String receiverId) async {
    final texte = _adminReplyController.text.trim();
    if (texte.isEmpty) return;

    try {
      await SupabaseService.sendMessage(
        content: texte,
        receiverId: receiverId,
        subject: 'Réponse du Support',
      );
      _adminReplyController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Message envoyé avec succès',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.green,
        ),
      );
      // Recharger les conversations
      _mutate(() {
        _messagesFuture = _fetchMessagesSafely();
      });
    } catch (e) {
      debugPrint('Error sending reply: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erreur: $e',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
