class Profile {
  const Profile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.avatarUrl,
    required this.active,
  });

  final String id;
  final String email;
  final String fullName;
  final String role;
  final String avatarUrl;
  final bool active;

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      role: json['role'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String? ?? '',
      active: json['active'] as bool? ?? false,
    );
  }
}
