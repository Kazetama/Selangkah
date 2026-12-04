/// Representasi satu entri catatan di tab Jurnal Perubahan.
class JournalNote {
  final String id;
  final DateTime createdAt;
  final String content;

  const JournalNote({
    required this.id,
    required this.createdAt,
    required this.content,
  });

  JournalNote copyWith({
    String? id,
    DateTime? createdAt,
    String? content,
  }) {
    return JournalNote(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      content: content ?? this.content,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'createdAt': createdAt.toIso8601String(),
      'content': content,
    };
  }

  factory JournalNote.fromJson(Map<String, dynamic> json) {
    return JournalNote(
      id: json['id'] as String,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      content: json['content'] as String? ?? '',
    );
  }
}
