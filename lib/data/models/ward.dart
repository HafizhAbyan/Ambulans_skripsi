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
