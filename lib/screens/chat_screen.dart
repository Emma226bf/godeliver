import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class Interlocuteur {
  final String id;
  final String nom;
  final String role; // 'Vendeur', 'Livreur', 'Acheteur', 'Admin'

  Interlocuteur({required this.id, required this.nom, required this.role});
}

class Message {
  final String id;
  final String contenu;
  final bool estMoi;
  final String heure;
  final bool lu;
  final String? senderName;

  Message({
    required this.id,
    required this.contenu,
    required this.estMoi,
    required this.heure,
    required this.lu,
    this.senderName,
  });
}

class ChatScreen extends StatefulWidget {
  final String nomInterlocuteur;
  final bool interlocuteurDisponible;
  final bool isSupportChat;
  final String? interlocuteurId;
  final List<Interlocuteur>? groupeInterlocuteurs;
  final String? roleInterlocuteur; // Pour l'avatar coloré

  const ChatScreen({
    super.key,
    required this.nomInterlocuteur,
    required this.interlocuteurDisponible,
    this.isSupportChat = false,
    this.interlocuteurId,
    this.groupeInterlocuteurs,
    this.roleInterlocuteur,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  final List<Message> _localMessages = [];
  Stream<List<Map<String, dynamic>>>? _messagesStream;
  bool _isSending = false;

  Color get _accentColor {
    final role = widget.roleInterlocuteur?.toLowerCase() ?? '';
    if (role.contains('livreur')) return const Color(0xFF2979FF); // Bleu livreur
    if (role.contains('vendeur') || role.contains('client_vendeur')) return const Color(0xFF00BFA5); // Turquoise vendeur
    if (role.contains('admin')) return const Color(0xFF7C4DFF); // Violet admin support
    if (role.contains('acheteur') || role.contains('client')) return const Color(0xFF1A56DB); // Bleu acheteur
    return const Color(0xFF2979FF);
  }

  @override
  void initState() {
    super.initState();
    _initStream();

    // Marquer les messages comme lus à l'ouverture
    if (widget.interlocuteurId != null) {
      SupabaseService.markConversationAsRead(widget.interlocuteurId!);
    }
  }

  void _initStream() {
    try {
      _messagesStream = SupabaseService.getMessagesStream(
        otherUserId: widget.interlocuteurId,
      );
    } catch (e) {
      debugPrint('Stream error: $e');
    }
  }

  List<Message> _filterMessages(List<Map<String, dynamic>> raw) {
    final myId = SupabaseService.client.auth.currentUser?.id;
    if (myId == null) return [];

    List<Map<String, dynamic>> filtered;

    if (widget.isSupportChat) {
      // Support chat: messages entre moi et l'admin (receiver_id IS NULL)
      filtered = raw.where((m) {
        final senderId = m['sender_id']?.toString() ?? '';
        final receiverId = m['receiver_id']?.toString() ?? '';
        return (senderId == myId && receiverId.isEmpty) ||
            (receiverId == myId && senderId != myId);
      }).toList();
    } else if (widget.groupeInterlocuteurs != null &&
        widget.groupeInterlocuteurs!.isNotEmpty) {
      final groupIds = widget.groupeInterlocuteurs!.map((e) => e.id).toList();
      filtered = raw.where((m) {
        final senderId = m['sender_id']?.toString() ?? '';
        final receiverId = m['receiver_id']?.toString() ?? '';
        return (senderId == myId && groupIds.contains(receiverId)) ||
            (groupIds.contains(senderId) && receiverId == myId);
      }).toList();
    } else if (widget.interlocuteurId != null) {
      final otherId = widget.interlocuteurId!;
      filtered = raw.where((m) {
        final senderId = m['sender_id']?.toString() ?? '';
        final receiverId = m['receiver_id']?.toString() ?? '';
        return (senderId == myId && receiverId == otherId) ||
            (senderId == otherId && receiverId == myId);
      }).toList();
    } else {
      return [];
    }

    // Trier par date croissante
    filtered.sort((a, b) {
      final da = DateTime.tryParse(a['created_at'] ?? '') ?? DateTime(2000);
      final db = DateTime.tryParse(b['created_at'] ?? '') ?? DateTime(2000);
      return da.compareTo(db);
    });

    return filtered.map((m) {
      final isMoi = m['sender_id']?.toString() == myId;
      final createdAt =
          DateTime.tryParse(m['created_at'] ?? '') ?? DateTime.now();
      String? senderName;
      if (!isMoi && widget.groupeInterlocuteurs != null) {
        try {
          final inter = widget.groupeInterlocuteurs!
              .firstWhere((e) => e.id == m['sender_id']);
          senderName = '${inter.role} - ${inter.nom}';
        } catch (_) {}
      }
      return Message(
        id: m['id'].toString(),
        contenu: m['content'] ?? '',
        estMoi: isMoi,
        heure:
            '${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}',
        lu: m['is_read'] == true,
        senderName: senderName,
      );
    }).toList();
  }

  void _envoyerMessage() async {
    final texte = _messageController.text.trim();
    if (texte.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    final messageTexte = texte;
    _messageController.clear();

    // Ajout local immédiat pour fluidité visuelle
    final localMsg = Message(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      contenu: messageTexte,
      estMoi: true,
      heure:
          '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
      lu: false,
    );
    setState(() => _localMessages.add(localMsg));

    try {
      if (widget.groupeInterlocuteurs != null &&
          widget.groupeInterlocuteurs!.isNotEmpty) {
        for (var inter in widget.groupeInterlocuteurs!) {
          await SupabaseService.sendMessage(
            content: messageTexte,
            receiverId: inter.id,
          );
        }
      } else if (widget.isSupportChat || widget.interlocuteurId != null) {
        await SupabaseService.sendMessage(
          content: messageTexte,
          receiverId: widget.isSupportChat ? null : widget.interlocuteurId,
        );
      }
    } catch (e) {
      debugPrint('Error sending message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _messagesStream,
              builder: (context, snapshot) {
                List<Message> dbMessages = [];

                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                  dbMessages = _filterMessages(snapshot.data!);
                }

                // Fusionner messages DB + locaux (éviter doublons)
                final allMessages = List<Message>.from(dbMessages);
                for (var local in _localMessages) {
                  if (!allMessages.any(
                    (m) =>
                        m.contenu == local.contenu &&
                        m.estMoi == local.estMoi &&
                        m.heure == local.heure,
                  )) {
                    allMessages.add(local);
                  }
                }

                if (allMessages.isEmpty) {
                  return _buildEmptyState();
                }

                // Utilisation de reverse: true pour une expérience de messagerie optimale
                final reversedMessages = allMessages.reversed.toList();

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  itemCount: reversedMessages.length,
                  itemBuilder: (context, index) {
                    final message = reversedMessages[index];
                    final bool showDate = index == reversedMessages.length - 1 ||
                        reversedMessages[index + 1].heure != message.heure;
                    return Column(
                      children: [
                        if (showDate)
                          _buildDateSeparator("Aujourd'hui"),
                        _buildBulle(message),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          _buildZoneSaisie(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final isSupport = widget.isSupportChat;
    final primaryColor = isSupport ? const Color(0xFF7C4DFF) : _accentColor;
    return AppBar(
      backgroundColor: primaryColor,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 28),
        onPressed: () => Navigator.pop(context),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          // Avatar avec badge
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.2),
            ),
            child: Icon(
              isSupport ? Icons.security_rounded : _roleIcon,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isSupport ? 'Support GoDeliver' : widget.nomInterlocuteur,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF00E676),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'En ligne',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.phone_rounded, color: Colors.white, size: 22),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.more_vert_rounded, color: Colors.white, size: 22),
          onPressed: () {},
        ),
      ],
    );
  }

  IconData get _roleIcon {
    final role = widget.roleInterlocuteur?.toLowerCase() ?? '';
    if (role.contains('livreur')) return Icons.delivery_dining;
    if (role.contains('vendeur') || role.contains('client_vendeur')) return Icons.store_rounded;
    if (role.contains('admin')) return Icons.admin_panel_settings;
    if (role.contains('acheteur') || role.contains('client')) return Icons.person;
    return Icons.support_agent;
  }

  Widget _buildEmptyState() {
    final accent = widget.isSupportChat ? const Color(0xFF7C4DFF) : _accentColor;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              color: accent,
              size: 32,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Commencez la conversation',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.isSupportChat
                ? 'Envoyez un message à Support GoDeliver'
                : 'Envoyez un message à ${widget.nomInterlocuteur}',
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF9CA3AF),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDateSeparator(String date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(child: Divider(color: Colors.grey.shade300, thickness: 0.8)),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              date,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ),
          Expanded(child: Divider(color: Colors.grey.shade300, thickness: 0.8)),
        ],
      ),
    );
  }

  Widget _buildBulle(Message message) {
    final accent = _accentColor;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: message.estMoi
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!message.estMoi) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.12),
              ),
              child: Icon(_roleIcon, color: accent, size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: message.estMoi
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (!message.estMoi && message.senderName != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 2),
                    child: Text(
                      message.senderName!,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                  ),
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.72,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: message.estMoi ? accent : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: message.estMoi
                          ? const Radius.circular(16)
                          : const Radius.circular(4),
                      bottomRight: message.estMoi
                          ? const Radius.circular(4)
                          : const Radius.circular(16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: message.estMoi
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.contenu,
                        style: TextStyle(
                          color: message.estMoi
                              ? Colors.white
                              : const Color(0xFF1A1A2E),
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            message.heure,
                            style: TextStyle(
                              fontSize: 9.5,
                              color: message.estMoi
                                  ? Colors.white60
                                  : Colors.grey.shade400,
                            ),
                          ),
                          if (message.estMoi) ...[
                            const SizedBox(width: 4),
                            Icon(
                              message.lu ? Icons.done_all : Icons.done,
                              size: 12,
                              color: message.lu
                                  ? Colors.white
                                  : Colors.white60,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (message.estMoi) const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildZoneSaisie() {
    final accent = widget.isSupportChat ? const Color(0xFF7C4DFF) : _accentColor;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SafeArea(
        child: Row(
          children: [
            // Zone de texte
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _messageController,
                  focusNode: _focusNode,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(fontSize: 14, color: Color(0xFF1F2937)),
                  decoration: const InputDecoration(
                    hintText: 'Écrire un message...',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13.5),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Bouton Envoyer
            GestureDetector(
              onTap: _envoyerMessage,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: _isSending
                    ? const Padding(
                        padding: EdgeInsets.all(11),
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
