import '../models/chat_message.dart';
import '../models/chat_session.dart';

class ChatService {
  // --- MOCK DATA ---
  final List<ChatSession> _mockSessions = [
    ChatSession(
      id: 'session_1',
      type: SessionType.vendeurAcheteur,
      participantIds: ['vendeur_1', 'acheteur_1'],
      orderId: 'cmd_123',
      lastMessage: ChatMessage(
        id: 'msg_1',
        sessionId: 'session_1',
        senderId: 'acheteur_1',
        receiverId: 'vendeur_1',
        content: 'Bonjour, ma commande a été expédiée ?',
        timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
        isRead: false,
      ),
      updatedAt: DateTime.now().subtract(const Duration(minutes: 5)),
    ),
    ChatSession(
      id: 'session_2',
      type: SessionType.acheteurLivreur,
      participantIds: ['acheteur_1', 'livreur_1'],
      orderId: 'cmd_124',
      lastMessage: ChatMessage(
        id: 'msg_2',
        sessionId: 'session_2',
        senderId: 'acheteur_1',
        receiverId: 'livreur_1',
        content: 'Vous êtes où ?',
        timestamp: DateTime.now().subtract(const Duration(minutes: 2)),
        isRead: true,
      ),
      updatedAt: DateTime.now().subtract(const Duration(minutes: 2)),
    )
  ];

  final List<ChatMessage> _mockMessages = [
    ChatMessage(
      id: 'msg_1',
      sessionId: 'session_1',
      senderId: 'acheteur_1',
      receiverId: 'vendeur_1',
      content: 'Bonjour, ma commande a été expédiée ?',
      timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
      isRead: false,
    ),
    ChatMessage(
      id: 'msg_2',
      sessionId: 'session_2',
      senderId: 'acheteur_1',
      receiverId: 'livreur_1',
      content: 'Vous êtes où ?',
      timestamp: DateTime.now().subtract(const Duration(minutes: 2)),
      isRead: true,
    ),
  ];
  // -----------------

  /// Récupère toutes les sessions de chat pour un utilisateur donné
  Future<List<ChatSession>> getSessionsForUser(String userId) async {
    // Simulation d'un délai réseau
    await Future.delayed(const Duration(seconds: 1));
    return _mockSessions.where((session) => session.participantIds.contains(userId)).toList();
  }

  /// Récupère l'historique des messages pour une session
  Future<List<ChatMessage>> getMessagesForSession(String sessionId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final messages = _mockMessages.where((msg) => msg.sessionId == sessionId).toList();
    // Trier du plus ancien au plus récent
    messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return messages;
  }

  /// Envoie un nouveau message
  Future<void> sendMessage(String sessionId, String senderId, String receiverId, String content) async {
    await Future.delayed(const Duration(milliseconds: 300));
    
    final newMessage = ChatMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      sessionId: sessionId,
      senderId: senderId,
      receiverId: receiverId,
      content: content,
      timestamp: DateTime.now(),
      isRead: false,
    );

    _mockMessages.add(newMessage);

    // Mettre à jour le dernier message de la session
    final sessionIndex = _mockSessions.indexWhere((s) => s.id == sessionId);
    if (sessionIndex != -1) {
      final oldSession = _mockSessions[sessionIndex];
      _mockSessions[sessionIndex] = ChatSession(
        id: oldSession.id,
        type: oldSession.type,
        participantIds: oldSession.participantIds,
        orderId: oldSession.orderId,
        lastMessage: newMessage,
        updatedAt: newMessage.timestamp,
      );
    }
  }

  /// Crée une nouvelle session de chat (ou retourne celle existante)
  Future<ChatSession> createOrGetSession({
    required String participant1Id,
    required String participant2Id,
    required SessionType type,
    String? orderId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));

    // Cherche si une session existe déjà
    for (var s in _mockSessions) {
      if (s.participantIds.contains(participant1Id) && 
          s.participantIds.contains(participant2Id) &&
          s.orderId == orderId) {
        return s;
      }
    }

    // Si elle n'existe pas, on la crée
    final newSession = ChatSession(
      id: 'session_${DateTime.now().millisecondsSinceEpoch}',
      type: type,
      participantIds: [participant1Id, participant2Id],
      orderId: orderId,
      updatedAt: DateTime.now(),
    );
    _mockSessions.add(newSession);
    return newSession;
  }
}
