class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.bikeTypes = const [],
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final List<dynamic> bikeTypes;

  bool get isAdmin => role == 'admin';
  bool get isUser => role == 'user';

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'user').toString(),
      bikeTypes: json['bike_types'] is List
          ? List<dynamic>.from(json['bike_types'] as List)
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'bike_types': bikeTypes,
      };
}
