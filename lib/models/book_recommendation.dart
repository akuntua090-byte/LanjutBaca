class BookRecommendation {
  const BookRecommendation({
    this.id,
    required this.title,
    required this.author,
    required this.course,
    required this.reason,
    this.submittedAt,
  });

  final int? id;
  final String title;
  final String author;
  final String course;
  final String reason;
  final DateTime? submittedAt;

  factory BookRecommendation.fromJson(Map<String, dynamic> json) {
    return BookRecommendation(
      id: json['id'] is int ? json['id'] as int : int.tryParse('${json['id']}'),
      title: json['title'] as String? ?? '',
      author: json['author'] as String? ?? '',
      course: json['course'] as String? ?? '',
      reason: json['reason'] as String? ?? (json['body'] as String? ?? ''),
      submittedAt: json['submittedAt'] is String
          ? DateTime.tryParse(json['submittedAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'title': title.trim(),
        'author': author.trim(),
        'course': course.trim(),
        'reason': reason.trim(),
        'body': '${author.trim()} - ${course.trim()}: ${reason.trim()}',
        'userId': 1,
        'submittedAt': (submittedAt ?? DateTime.now()).toIso8601String(),
      };
}
