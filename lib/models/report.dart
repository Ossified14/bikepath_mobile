class Report {
  const Report({
    required this.id,
    this.reporterId,
    this.reporterName,
    required this.latitude,
    required this.longitude,
    this.address,
    this.photoUrl,
    required this.description,
    required this.status,
    this.verifierName,
    this.verifiedAt,
    this.createdAt,
  });

  final int id;
  final int? reporterId;
  final String? reporterName;
  final double latitude;
  final double longitude;
  final String? address;
  final String? photoUrl;
  final String description;
  final String status;
  final String? verifierName;
  final String? verifiedAt;
  final String? createdAt;

  int? get ownerId => reporterId;
  bool get isPending => status == 'pending';

  factory Report.fromJson(Map<String, dynamic> json) {
    final reporter = json['reporter'];
    final verifier = json['verifier'];

    final rId = (json['reporter_id'] as num?)?.toInt() ??
        (reporter is Map<String, dynamic>
            ? (reporter['id'] as num?)?.toInt()
            : null);

    return Report(
      id: (json['id'] as num?)?.toInt() ?? 0,
      reporterId: rId,
      reporterName: reporter is Map<String, dynamic>
          ? reporter['name']?.toString()
          : null,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      address: json['address']?.toString(),
      photoUrl: json['photo_url']?.toString(),
      description: (json['description'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      verifierName: verifier is Map<String, dynamic>
          ? verifier['name']?.toString()
          : null,
      verifiedAt: json['verified_at']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}
