class Deck {
  const Deck({
    required this.id,
    required this.name,
    required this.description,
    required this.colorValue,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final int colorValue;
  final DateTime updatedAt;
}
