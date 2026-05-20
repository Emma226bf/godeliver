import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class Message {
  final String id;
  final String contenu;
  final bool estMoi;
  final String heure;
  final bool lu;

  Message({
    required this.id,
    required this.contenu,
    required this.estMoi,
    required this.heure,
    required this.lu,
  });
}

class ChatScreen extends StatefulWidget {
  final String nomInterlocuteur;
  final bool interlocuteurDisponible;
  final bool isSupportChat;

  const ChatScreen({
    super.key,
    required this.nomInterlocuteur,
    required this.interlocuteurDisponible,
    this.isSupportChat = false,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final List<Message> _messages;

  @override
  void initState() {
    super.initState();
    _messages = widget.isSupportChat
        ? [
            Message(
              id: '1',
              contenu: 'Bonjour ! Je suis Support GoDeliver, comment puis-je vous aider aujourd\'hui ?',
              estMoi: false,
              heure: '10:32',
              lu: true,
            ),
          ]
        : [
            Message(
              id: '1',
              contenu: 'Bonjour ! Je suis en route pour récupérer votre colis.',
              estMoi: false,
              heure: '10:32',
              lu: true,
            ),
            Message(
              id: '2',
              contenu: 'Bonjour ! Merci, je vous attends.',
              estMoi: true,
              heure: '10:33',
              lu: true,
            ),
            Message(
              id: '3',
              contenu: 'Je serai là dans environ 10 minutes.',
              estMoi: false,
              heure: '10:34',
              lu: true,
            ),
            Message(
              id: '4',
              contenu: 'D\'accord, merci !',
              estMoi: true,
              heure: '10:35',
              lu: true,
            ),
          ];
  }

  Stream<List<Map<String, dynamic>>>? _messagesStream;

  @override
  void initState() {
    super.initState();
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

    // Envoi via Supabase
    try {
      await SupabaseService.sendMessage(content: texte);
    } catch (e) {
      debugPrint('Error sending message: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur Supabase: $e'), backgroundColor: Colors.red),
      );
      // Fallback au fonctionnement local si erreur
      setState(() {
        _messages.add(Message(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          contenu: texte,
          estMoi: true,
          heure: '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
          lu: false,
        ));
      });
    }

    _messageController.clear();

    // Scroll vers le bas
    Future.delayed(const Duration(milliseconds: 100), () {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });

    // Simuler réponse automatique
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _messages.add(Message(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            contenu: widget.isSupportChat
                ? 'Merci, votre message a bien été reçu. Un conseiller reviendra vers vous sous peu.'
                : 'Message reçu, merci !',
            estMoi: false,
            heure:
                '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
            lu: false,
          ));
        });
        Future.delayed(const Duration(milliseconds: 100), () {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        });
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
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
                color: Colors.white.withOpacity(0.2),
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
                          color: Colors.white70, fontSize: 11),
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
          // ── Messages ──
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _messagesStream,
              builder: (context, snapshot) {
                List<Message> displayMessages = _messages; // Fallback mock par défaut

                return Column(
                  children: [
                    if (afficherDate && index == 0)
                      _buildDateSeparator('Aujourd\'hui'),
                    _buildBulle(message),
                  ],
                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                  final myId = SupabaseService.client.auth.currentUser?.id;
                  
                  // Filtrer les messages pour cet utilisateur (s'il s'agit du client)
                  // On récupère tous les messages envoyés PAR ou POUR l'utilisateur actuel
                  final rawData = snapshot.data!.where((m) => 
                    m['sender_id'] == myId || m['receiver_id'] == myId || m['receiver_id'] == null
                  ).toList();

                  displayMessages = rawData.map((m) {
                    final isMoi = m['sender_id'] == myId;
                    DateTime createdAt = DateTime.tryParse(m['created_at'] ?? '') ?? DateTime.now();
                    return Message(
                      id: m['id'].toString(),
                      contenu: m['content'] ?? '',
                      estMoi: isMoi,
                      heure: '${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}',
                      lu: m['is_read'] == true,
                    );
                  }).toList();
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: displayMessages.length,
                  itemBuilder: (context, index) {
                    final message = displayMessages[index];
                    final bool afficherDate = index == 0 ||
                        displayMessages[index - 1].heure != message.heure;

                    return Column(
                      children: [
                        if (afficherDate && index == 0)
                          _buildDateSeparator('Aujourd\'hui / Today'),
                        _buildBulle(message),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // ── Zone de saisie ──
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
          // Avatar interlocuteur
          if (!message.estMoi) ...[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2979FF).withOpacity(0.1),
              ),
              child: const Icon(Icons.person,
                  color: Color(0xFF2979FF), size: 18),
            ),
            const SizedBox(width: 6),
          ],

          // Bulle message
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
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
                    color: Colors.black.withOpacity(0.05),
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
                          message.lu
                              ? Icons.done_all
                              : Icons.done,
                          size: 14,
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
          ),

          // Espace côté droit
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
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Bouton emoji/fichier
            GestureDetector(
              onTap: () {},
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFF5F7FA),
                ),
                child: const Icon(Icons.emoji_emotions_outlined,
                    color: Colors.grey, size: 22),
              ),
            ),
            const SizedBox(width: 8),

            // Champ texte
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
                    hintStyle:
                        TextStyle(color: Colors.grey, fontSize: 13),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                  onSubmitted: (_) => _envoyerMessage(),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Bouton envoyer
            GestureDetector(
              onTap: _envoyerMessage,
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF2979FF),
                ),
                child: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
