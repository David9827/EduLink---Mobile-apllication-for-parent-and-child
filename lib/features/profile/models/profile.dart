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
