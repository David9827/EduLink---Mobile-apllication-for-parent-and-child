class User {
  const User({
    required this.id,
    required this.email,
    required this.displayName,
    required this.fullName,
  });

  final String id;
  final String email;
  final String displayName;
  final String fullName;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
    );
  }
}
