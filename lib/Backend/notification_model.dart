enum NotifType { nouvelleDemande, demandeAnnulee, commandeAcceptee, commandeRefusee, livraisonEnRoute, livraisonLivree, nouvelleCommande, commandePayee, messageAdmin, nouveauMessage, bienvenue, motDePasseModifie, }

class NotificationModel {
  final String id;
  final String userId;
  final String titre;
  final String corps;
  final NotifType type;
  final String? referenceId;
  final bool lue;
  final DateTime createdAt;

  const NotificationModel({required this.id, required this.userId, required this.titre, required this.corps, required this.type, this.referenceId, required this.lue, required this.createdAt});

  factory NotificationModel.fromMap(Map<String, dynamic> m) {
    return NotificationModel(
      id: m['id'] as String, userId: m['user_id'] as String,
      titre: m['titre'] as String, corps: m['corps'] as String,
      type: NotifType.values.firstWhere((e) => e.name == m['type'], orElse: () => NotifType.nouveauMessage),
      referenceId: m['reference_id'] as String?,
      lue: m['lue'] as bool? ?? false,
      createdAt: DateTime.parse(m['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() => {'user_id': userId, 'titre': titre, 'corps': corps, 'type': type.name, 'reference_id': referenceId, 'lue': lue};

  NotificationModel copyWith({bool? lue}) => NotificationModel(id: id, userId: userId, titre: titre, corps: corps, type: type, referenceId: referenceId, lue: lue ?? this.lue, createdAt: createdAt);
}
