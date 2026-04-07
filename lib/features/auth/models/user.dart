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
    String pickString(List<String> keys) {
      for (final key in keys) {
        final value = json[key];
        if (value is String && value.trim().isNotEmpty) {
          return value.trim();
        }
      }
      return '';
    }

    return User(
      id: pickString(const ['id', 'userId', 'uuid']),
      email: pickString(const ['email']),
      displayName: pickString(const ['displayName', 'name', 'username']),
      fullName: pickString(const ['fullName', 'name']),
    );
  }
}
