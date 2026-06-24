import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class Interlocuteur {
  final String id;
  final String nom;
  final String role; // 'Vendeur', 'Livreur', etc.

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

  const ChatScreen({
    super.key,
    required this.nomInterlocuteur,
    required this.interlocuteurDisponible,
    this.isSupportChat = false,
    this.interlocuteurId,
    this.groupeInterlocuteurs,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final List<Message> _messages;
  late final List<Message> _localMessages;
  Stream<List<Map<String, dynamic>>>? _messagesStream;

  @override
  void initState() {
    super.initState();
    _messages = [];
    _localMessages = [];

    // Si c'est un chat de démo (pas d'ID et pas un chat support), on ajoute un message initial
    if (widget.interlocuteurId == null &&
        !widget.isSupportChat &&
        widget.groupeInterlocuteurs == null) {
      _messages.add(
        Message(
          id: 'mock_1',
          contenu: 'Bonjour !',
          estMoi: false,
          heure:
              '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
          lu: true,
        ),
      );
    }

    _initStream();
  }

  void _initStream() {
    try {
      _messagesStream = SupabaseService.client
          .from('messages')
          .stream(primaryKey: ['id'])
          .order('created_at', ascending: true);
    } catch (e) {
      debugPrint('Stream error: $e');
    }
  }

  void _envoyerMessage() async {
    final texte = _messageController.text.trim();
    if (texte.isEmpty) return;

    try {
      final messageTexte = texte;
      setState(() {
        _localMessages.add(
          Message(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            contenu: messageTexte,
            estMoi: true,
            heure:
                '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
            lu: false,
          ),
        );
      });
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
      } else {
        // Mode démo : on simule une réponse locale après 1 seconde
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            setState(() {
              _localMessages.add(
                Message(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  contenu: 'Ceci est un message de démonstration.',
                  estMoi: false,
                  heure:
                      '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
                  lu: true,
                ),
              );
            });
            if (_scrollController.hasClients) {
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent + 100,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error sending message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }

    _messageController.clear();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    // Les fausses réponses locales ont été retirées pour utiliser la vraie base de données.
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2979FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.2),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.nomInterlocuteur,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.interlocuteurDisponible
                            ? const Color(0xFF43A047)
                            : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      widget.interlocuteurDisponible
                          ? 'En ligne'
                          : 'Hors ligne',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.phone, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _messagesStream,
              builder: (context, snapshot) {
                List<Message> displayMessages = _messages;

                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                  final myId = SupabaseService.client.auth.currentUser?.id;
                  final rawData = snapshot.data!.where((m) {
                    if (widget.isSupportChat) {
                      return (m['sender_id'] == myId &&
                              m['receiver_id'] == null) ||
                          (m['receiver_id'] == myId && m['sender_id'] == null);
                    } else if (widget.groupeInterlocuteurs != null &&
                        widget.groupeInterlocuteurs!.isNotEmpty) {
                      final groupIds = widget.groupeInterlocuteurs!
                          .map((e) => e.id)
                          .toList();
                      return (m['sender_id'] == myId &&
                              groupIds.contains(m['receiver_id'])) ||
                          (groupIds.contains(m['sender_id']) &&
                              m['receiver_id'] == myId);
                    } else if (widget.interlocuteurId != null) {
                      return (m['sender_id'] == myId &&
                              m['receiver_id'] == widget.interlocuteurId) ||
                          (m['sender_id'] == widget.interlocuteurId &&
                              m['receiver_id'] == myId);
                    }
                    return false;
                  }).toList();

                  displayMessages = rawData.map((m) {
                    final isMoi = m['sender_id'] == myId;
                    final createdAt =
                        DateTime.tryParse(m['created_at'] ?? '') ??
                        DateTime.now();

                    String? senderName;
                    if (!isMoi && widget.groupeInterlocuteurs != null) {
                      try {
                        final inter = widget.groupeInterlocuteurs!.firstWhere(
                          (e) => e.id == m['sender_id'],
                        );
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

                  // Filtrer les doublons de mes propres messages dans le cas d'un envoi de groupe
                  if (widget.groupeInterlocuteurs != null &&
                      widget.groupeInterlocuteurs!.isNotEmpty) {
                    final uniqueMessages = <String, Message>{};
                    for (var msg in displayMessages) {
                      final key = msg.estMoi
                          ? '${msg.contenu}_${msg.heure}'
                          : msg.id;
                      if (!uniqueMessages.containsKey(key)) {
                        uniqueMessages[key] = msg;
                      }
                    }
                    displayMessages = uniqueMessages.values.toList();
                  }

                  // Ajouter les messages locaux qui ne sont pas encore dans la BDD (basé sur le contenu récent pour éviter les doublons grossiers)
                  for (var localMsg in _localMessages) {
                    if (!displayMessages.any(
                      (msg) =>
                          msg.contenu == localMsg.contenu &&
                          msg.estMoi == localMsg.estMoi,
                    )) {
                      displayMessages.add(localMsg);
                    }
                  }
                } else {
                  displayMessages = List.from(_messages)
                    ..addAll(_localMessages);
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  itemCount: displayMessages.length,
                  itemBuilder: (context, index) {
                    final message = displayMessages[index];
                    final bool afficherDate =
                        index == 0 ||
                        displayMessages[index - 1].heure != message.heure;
                    return Column(
                      children: [
                        if (afficherDate && index == 0)
                          _buildDateSeparator('Aujourd\'hui'),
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

  Widget _buildDateSeparator(String date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(child: Divider(color: Colors.grey.shade300)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              widget.isSupportChat ? 'Aujourd\'hui' : date,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ),
          Expanded(child: Divider(color: Colors.grey.shade300)),
        ],
      ),
    );
  }

  Widget _buildBulle(Message message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: message.estMoi
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!message.estMoi) ...[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2979FF).withValues(alpha: 0.1),
              ),
              child: const Icon(
                Icons.person,
                color: Color(0xFF2979FF),
                size: 18,
              ),
            ),
            const SizedBox(width: 6),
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
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.72,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: message.estMoi
                        ? const Color(0xFF2979FF)
                        : Colors.white,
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
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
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
                          fontSize: 13,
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
                              fontSize: 10,
                              color: message.estMoi
                                  ? Colors.white60
                                  : Colors.grey,
                            ),
                          ),
                          if (message.estMoi) ...[
                            const SizedBox(width: 4),
                            Icon(
                              message.lu ? Icons.done_all : Icons.done,
                              size: 14,
                              color: message.lu ? Colors.white : Colors.white60,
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
          if (message.estMoi) const SizedBox(width: 6),
        ],
      ),
    );
  }

  Widget _buildZoneSaisie() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            GestureDetector(
              onTap: () {},
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFF5F7FA),
                ),
                child: const Icon(
                  Icons.emoji_emotions_outlined,
                  color: Colors.grey,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _messageController,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'Écrire un message...',
                    hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                  onSubmitted: (_) => _envoyerMessage(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _envoyerMessage,
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF2979FF),
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
