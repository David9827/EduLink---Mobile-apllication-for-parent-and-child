class Profile {
  const Profile({
    required this.id,
    required this.email,
    required this.phone,
    required this.fullName,
    required this.bio,
    required this.role,
    required this.avatarUrl,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String email;
  final String phone;
  final String fullName;
  final String bio;
  final String role;
  final String avatarUrl;
  final bool active;
  final String createdAt;
  final String updatedAt;

  Profile copyWith({
    String? id,
    String? email,
    String? phone,
    String? fullName,
    String? bio,
    String? role,
    String? avatarUrl,
    bool? active,
    String? createdAt,
    String? updatedAt,
  }) {
    return Profile(
      id: id ?? this.id,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      fullName: fullName ?? this.fullName,
      bio: bio ?? this.bio,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      bio: json['bio'] as String? ?? '',
      role: json['role'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String? ?? '',
      active: json['active'] as bool? ?? false,
      createdAt: json['createdAt'] as String? ?? '',
      updatedAt: json['updatedAt'] as String? ?? '',
    );
  }
}
