import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';

class ChatScreen extends StatefulWidget {
  final String nomInterlocuteur;
  final bool interlocuteurDisponible;

  /// ID de l'interlocuteur pour une conversation privée (ex: client,
  /// livreur). Laisser à null pour une conversation avec le Support
  /// (admin) — dans ce cas les messages envoyés ont `receiver_id: null`
  /// et sont routés vers l'admin côté backend.
  final String? interlocuteurId;

  /// Libellé optionnel affiché sous le nom (ex: "Acheteur", "Support").
  final String? roleInterlocuteur;

  const ChatScreen({
    super.key,
    required this.nomInterlocuteur,
    required this.interlocuteurDisponible,
    this.interlocuteurId,
    this.roleInterlocuteur,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;

  String? get _myId => SupabaseService.client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    // Marque les messages de cet interlocuteur comme lus à l'ouverture,
    // seulement pertinent pour une conversation privée (on connaît
    // l'expéditeur). Pour le Support, on laisse tel quel pour l'instant.
    if (widget.interlocuteurId != null) {
      SupabaseService.markConversationAsRead(widget.interlocuteurId!);
    }
  }

  Future<void> _envoyerMessage() async {
    final texte = _messageController.text.trim();
    if (texte.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      await SupabaseService.sendMessage(
        content: texte,
        receiverId: widget.interlocuteurId,
        subject: widget.interlocuteurId == null
            ? 'Message Support'
            : 'Message',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Échec de l'envoi : $e"),
            backgroundColor: Colors.red,
          ),
        );
        // On remet le texte dans le champ pour ne pas le perdre.
        _messageController.text = texte;
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }

    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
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

  String _formatHeure(dynamic rawDate) {
    if (rawDate == null) return '';
    try {
      final dt = DateTime.parse(rawDate.toString()).toLocal();
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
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
                if (widget.roleInterlocuteur != null)
                  Text(
                    widget.roleInterlocuteur!,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  )
                else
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
      ),
      body: Column(
        children: [
          // ── Messages (temps quasi-réel via Supabase) ──
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: SupabaseService.getConversationStream(
                otherUserId: widget.interlocuteurId,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Erreur de chargement des messages : ${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                  );
                }
                final messages = snapshot.data ?? [];
                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      widget.interlocuteurId == null
                          ? 'Aucun message pour le moment.\nÉcrivez au support pour commencer.'
                          : 'Aucun message pour le moment.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  );
                }

                // Défilement automatique en bas après le rendu.
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollController.hasClients) {
                    _scrollController.jumpTo(
                      _scrollController.position.maxScrollExtent,
                    );
                  }
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final bool estMoi = msg['sender_id'] == _myId;
                    return _buildBulle(
                      contenu: (msg['content'] as String?) ?? '',
                      estMoi: estMoi,
                      heure: _formatHeure(msg['created_at']),
                      lu: msg['is_read'] == true,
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

  Widget _buildBulle({
    required String contenu,
    required bool estMoi,
    required String heure,
    required bool lu,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment:
            estMoi ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!estMoi) ...[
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
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: estMoi ? const Color(0xFF2979FF) : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: estMoi
                      ? const Radius.circular(16)
                      : const Radius.circular(4),
                  bottomRight: estMoi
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
                crossAxisAlignment:
                    estMoi ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Text(
                    contenu,
                    style: TextStyle(
                      color: estMoi ? Colors.white : const Color(0xFF1A1A2E),
                      fontSize: 13,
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
                          fontSize: 10,
                          color: estMoi ? Colors.white60 : Colors.grey,
                        ),
                      ),
                      if (estMoi) ...[
                        const SizedBox(width: 4),
                        Icon(
                          lu ? Icons.done_all : Icons.done,
                          size: 14,
                          color: lu ? Colors.white : Colors.white60,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (estMoi) const SizedBox(width: 6),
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
                    hintText: 'Écrire un message',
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
              onTap: _isSending ? null : _envoyerMessage,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isSending
                      ? const Color(0xFF2979FF).withValues(alpha: 0.5)
                      : const Color(0xFF2979FF),
                ),
                child: _isSending
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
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
