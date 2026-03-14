class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.name,
    required this.age,
    required this.avatarUrl,
  });

  final String id;
  final String name;
  final int? age;
  final String avatarUrl;

  factory ChildProfile.fromJson(Map<String, dynamic> json) {
    return ChildProfile(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      age: json['age'] as int?,
      avatarUrl: json['avatarUrl'] as String? ?? '',
    );
  }
}
