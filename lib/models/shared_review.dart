class SharedReviewRequest {
  const SharedReviewRequest({
    required this.bookKey,
    required this.title,
    required this.rating,
    required this.notes,
    required this.authorName,
  });

  final String bookKey;
  final String title;
  final int rating;
  final String notes;
  final String authorName;

  Map<String, dynamic> toJson() => {
        'bukuKey': bookKey,
        'judul': title.trim(),
        'nilai': rating.clamp(1, 5),
        'catatan': notes.trim(),
        'nama': authorName.trim().isEmpty ? 'Anonim' : authorName.trim(),
      };
}

class SharedReviewResponse {
  const SharedReviewResponse({
    required this.id,
    required this.bookKey,
    required this.title,
    required this.sentAt,
  });

  final int id;
  final String bookKey;
  final String title;
  final DateTime sentAt;
}
