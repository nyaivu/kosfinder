/// Model data properti kos sesuai skema tabel `public.kos`.
class Kos {
  final String id;
  final String ownerId;
  final String name;
  final String area;
  final int monthlyPrice;
  final List<String> facilities;
  final bool isAvailable;
  final String description;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Kos({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.area,
    required this.monthlyPrice,
    required this.facilities,
    required this.isAvailable,
    this.description = '',
    this.createdAt,
    this.updatedAt,
  });

  /// Membentuk instance [Kos] dari JSON baris Supabase.
  factory Kos.fromJson(Map<String, dynamic> json) {
    final rawFacilities = json['facilities'];
    final facilities = rawFacilities is List
        ? rawFacilities.map((item) => item.toString()).toList()
        : <String>[];

    return Kos(
      id: json['id']?.toString() ?? '',
      ownerId: json['owner_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      area: json['area']?.toString() ?? '',
      monthlyPrice: (json['monthly_price'] as num?)?.toInt() ?? 0,
      facilities: facilities,
      isAvailable: json['is_available'] as bool? ?? true,
      description: json['description']?.toString() ?? '',
      createdAt: _parseDateTime(json['created_at']),
      updatedAt: _parseDateTime(json['updated_at']),
    );
  }

  /// Mengubah instance [Kos] menjadi map JSON sesuai kolom tabel `public.kos`.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_id': ownerId,
      'name': name,
      'area': area,
      'monthly_price': monthlyPrice,
      'facilities': facilities,
      'is_available': isAvailable,
      'description': description,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  static DateTime? _parseDateTime(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
