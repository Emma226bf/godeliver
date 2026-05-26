enum UserRole {
  acheteur,
  vendeur,
  livreur,
}

class UserModel {
  final String id;
  final String name;
  final UserRole role;
  final String? profileImageUrl;

  const UserModel({
    required this.id,
    required this.name,
    required this.role,
    this.profileImageUrl,
  });

  // Utile plus tard pour convertir depuis/vers JSON (Firebase/Supabase)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      name: json['name'] as String,
      role: UserRole.values.firstWhere((e) => e.toString() == 'UserRole.${json['role']}'),
      profileImageUrl: json['profileImageUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'role': role.toString().split('.').last,
      'profileImageUrl': profileImageUrl,
    };
  }
}
