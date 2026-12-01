class Affirmation {
  const Affirmation({
    required this.id,
    required this.text,
    required this.createdAt,
    this.isActive = true,
    this.category = 'Personal',
  });

  final String id;
  final String text;
  final DateTime createdAt;
  final bool isActive;
  final String category;

  Affirmation copyWith({
    String? text,
    bool? isActive,
    String? category,
  }) => Affirmation(
        id: id,
        text: text ?? this.text,
        createdAt: createdAt,
        isActive: isActive ?? this.isActive,
        category: category ?? this.category,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        'isActive': isActive,
        'category': category,
      };

  factory Affirmation.fromJson(Map<String, dynamic> json) => Affirmation(
        id: json['id'] as String,
        text: json['text'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        isActive: json['isActive'] as bool? ?? true,
        category: json['category'] as String? ?? 'Personal',
      );
}
