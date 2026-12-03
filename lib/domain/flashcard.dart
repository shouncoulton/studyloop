class Flashcard {
  const Flashcard({
    required this.id,
    required this.deckId,
    required this.front,
    required this.back,
    required this.tags,
    required this.easeFactor,
    required this.intervalDays,
    required this.repetitions,
    required this.dueDate,
  });

  final String id;
  final String deckId;
  final String front;
  final String back;
  final String tags;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final DateTime dueDate;

  List<String> get tagList => tags.isEmpty ? const [] : tags.split(',');
}

String normalizeTags(String raw) {
  final seen = <String>{};
  for (final part in raw.split(',')) {
    final tag = part.trim().toLowerCase();
    if (tag.isNotEmpty) seen.add(tag);
  }
  return seen.join(',');
}
