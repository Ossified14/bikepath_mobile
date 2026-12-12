class BikeRoute {
  const BikeRoute({
    required this.id,
    required this.name,
    this.description,
    required this.distance,
    required this.difficulty,
    required this.isPublished,
    this.createdById,
    this.creatorName,
    this.pointCount = 0,
    this.createdAt,
  });

  final int id;
  final String name;
  final String? description;
  final double distance;
  final String difficulty;
  final bool isPublished;
  final int? createdById;
  final String? creatorName;
  final int pointCount;
  final String? createdAt;

  factory BikeRoute.fromJson(Map<String, dynamic> json) {
    final creator = json['creator'];
    final createdBy = json['created_by'];

    int? ownerId;
    String? ownerName;

    if (creator is Map<String, dynamic>) {
      ownerId = (creator['id'] as num?)?.toInt();
      ownerName = creator['name']?.toString();
    }
    if (createdBy is Map<String, dynamic>) {
      ownerId ??= (createdBy['id'] as num?)?.toInt();
      ownerName ??= createdBy['name']?.toString();
    } else if (createdBy is num) {
      ownerId ??= createdBy.toInt();
    }

    final rawPath = json['path'];
    final count = rawPath is List ? rawPath.length : 0;

    return BikeRoute(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      distance: (json['distance'] as num?)?.toDouble() ?? 0.0,
      difficulty: (json['difficulty'] ?? 'easy').toString(),
      isPublished: json['is_published'] == true || json['is_published'] == 1,
      createdById: ownerId,
      creatorName: ownerName,
      pointCount: count,
      createdAt: json['created_at']?.toString(),
    );
  }

  BikeRoute copyWith({bool? isPublished}) {
    return BikeRoute(
      id: id,
      name: name,
      description: description,
      distance: distance,
      difficulty: difficulty,
      isPublished: isPublished ?? this.isPublished,
      createdById: createdById,
      creatorName: creatorName,
      pointCount: pointCount,
      createdAt: createdAt,
    );
  }
}
