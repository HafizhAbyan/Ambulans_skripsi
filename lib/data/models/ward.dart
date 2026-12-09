class Ward {
  const Ward({
    required this.id,
    required this.name,
    required this.floor,
    required this.building,
  });

  final String id;
  final String name;
  final String floor;
  final String building;

  String get displayName => '$name ($building - $floor)';

  factory Ward.fromJson(Map<String, dynamic> json) {
    return Ward(
      id: json['id'] as String,
      name: json['name'] as String,
      floor: json['floor'] as String,
      building: json['building'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'floor': floor,
      'building': building,
    };
  }

  Ward copyWith({
    String? name,
    String? floor,
    String? building,
  }) {
    return Ward(
      id: id,
      name: name ?? this.name,
      floor: floor ?? this.floor,
      building: building ?? this.building,
    );
  }
}
