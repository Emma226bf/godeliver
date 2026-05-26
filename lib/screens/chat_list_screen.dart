import 'package:flutter/material.dart';
import '../Backend/services/chat_service.dart';
import '../Backend/models/chat_session.dart';
import 'chat_detail_screen.dart';

class ChatListScreen extends StatefulWidget {
  final String currentUserId;
  final String currentUserName;

  const ChatListScreen({
    super.key, 
    required this.currentUserId,
    required this.currentUserName,
  });

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final ChatService _chatService = ChatService();
  bool _isLoading = true;
  List<ChatSession> _sessions = [];

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() => _isLoading = true);
    try {
      final sessions = await _chatService.getSessionsForUser(widget.currentUserId);
      setState(() {
        _sessions = sessions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A56DB),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Messagerie',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              widget.currentUserName,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : _sessions.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: _loadSessions,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _sessions.length,
                itemBuilder: (context, index) {
                  final session = _sessions[index];
                  return _buildChatTile(session);
                },
              ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.chat_bubble_outline_rounded, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text('Aucune discussion en cours', style: TextStyle(fontSize: 15, color: Colors.grey.shade500)),
        ],
      ),
    );
  }

  Widget _buildChatTile(ChatSession session) {
    // Déterminer l'ID de l'autre participant
    final otherUserId = session.participantIds.firstWhere(
      (id) => id != widget.currentUserId, 
      orElse: () => 'Inconnu'
    );
    
    final lastMsg = session.lastMessage;
    final hasUnread = lastMsg != null && !lastMsg.isRead && lastMsg.receiverId == widget.currentUserId;

    // Titre dynamique basé sur le type
    String titlePrefix = "";
    if (session.type == SessionType.vendeurLivreur) {
      titlePrefix = "[Livreur] ";
    } else if (session.type == SessionType.vendeurAcheteur) {
      titlePrefix = "[Acheteur] ";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
        border: hasUnread ? Border.all(color: const Color(0xFF1A56DB).withOpacity(0.3)) : null,
      ),
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatDetailScreen(
                session: session,
                currentUserId: widget.currentUserId,
                otherUserName: '$titlePrefix$otherUserId', // Pour le mock, on affiche l'ID
              ),
            ),
          ).then((_) => _loadSessions()); // Recharger après le retour
        },
        contentPadding: const EdgeInsets.all(12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          width: 50, height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [const Color(0xFF1A56DB).withOpacity(0.15), const Color(0xFF00BFA5).withOpacity(0.15)],
            ),
          ),
          child: const Icon(Icons.person, color: Color(0xFF1A56DB), size: 28),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '$titlePrefix$otherUserId',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: hasUnread ? FontWeight.bold : FontWeight.w600,
                  fontSize: 14,
                  color: const Color(0xFF1A1A2E),
                ),
              ),
            ),
            if (lastMsg != null)
              Text(
                '${lastMsg.timestamp.hour}:${lastMsg.timestamp.minute.toString().padLeft(2, '0')}',
                style: TextStyle(fontSize: 11, color: hasUnread ? const Color(0xFF1A56DB) : Colors.grey.shade400)
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  lastMsg?.content ?? 'Aucun message',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: hasUnread ? const Color(0xFF1A1A2E) : Colors.grey.shade500,
                    fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
              if (hasUnread)
                Container(
                  width: 10, height: 10,
                  decoration: const BoxDecoration(color: Color(0xFF1A56DB), shape: BoxShape.circle),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
