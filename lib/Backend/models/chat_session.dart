import 'chat_message.dart';

enum SessionType {
  vendeurAcheteur,
  vendeurLivreur,
  acheteurLivreur,
}

class ChatSession {
  final String id;
  final SessionType type;
  final List<String> participantIds;
  final String? orderId; // Optionnel : ID de la commande concernée
  final ChatMessage? lastMessage;
  final DateTime updatedAt;

  const ChatSession({
    required this.id,
    required this.type,
    required this.participantIds,
    this.orderId,
    this.lastMessage,
    required this.updatedAt,
  });

  // Prêt pour l'intégration base de données
  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      id: json['id'] as String,
      type: SessionType.values.firstWhere((e) => e.toString() == 'SessionType.${json['type']}'),
      participantIds: List<String>.from(json['participantIds']),
      orderId: json['orderId'] as String?,
      lastMessage: json['lastMessage'] != null ? ChatMessage.fromJson(json['lastMessage']) : null,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.toString().split('.').last,
      'participantIds': participantIds,
      'orderId': orderId,
      'lastMessage': lastMessage?.toJson(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
