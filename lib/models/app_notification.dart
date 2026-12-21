enum AppNotificationType {
  readingReminder('readingReminder'),
  reviewShared('reviewShared'),
  fcm('fcm');

  const AppNotificationType(this.value);
  final String value;

  static AppNotificationType fromValue(String? raw) {
    for (final item in AppNotificationType.values) {
      if (item.value == raw) return item;
    }
    return AppNotificationType.fcm;
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.type,
    this.isRead = false,
    this.bookId,
    this.bookTitle,
    this.coverUrl,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final AppNotificationType type;
  final bool isRead;
  final String? bookId;
  final String? bookTitle;
  final String? coverUrl;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      createdAt: createdAt,
      type: type,
      isRead: isRead ?? this.isRead,
      bookId: bookId,
      bookTitle: bookTitle,
      coverUrl: coverUrl,
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json, {String? id}) {
    final rawCreated = json['createdAt'];
    DateTime parsedDate;
    if (rawCreated is String) {
      parsedDate = DateTime.tryParse(rawCreated) ?? DateTime.now();
    } else if (rawCreated is int) {
      parsedDate = DateTime.fromMillisecondsSinceEpoch(rawCreated);
    } else {
      parsedDate = DateTime.now();
    }

    return AppNotification(
      id: id ?? (json['id'] as String? ?? 'notif_${parsedDate.millisecondsSinceEpoch}'),
      title: json['title'] as String? ?? 'Notifikasi LanjutBaca',
      body: json['body'] as String? ?? '',
      createdAt: parsedDate,
      type: AppNotificationType.fromValue(json['type'] as String?),
      isRead: json['isRead'] as bool? ?? false,
      bookId: json['bookId'] as String?,
      bookTitle: json['bookTitle'] as String?,
      coverUrl: json['coverUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title.length > 300 ? title.substring(0, 300) : title,
        'body': body.length > 1000 ? body.substring(0, 1000) : body,
        'type': type.value,
        'isRead': isRead,
        if (bookId != null) 'bookId': bookId,
        if (bookTitle != null) 'bookTitle': bookTitle,
        if (coverUrl != null && coverUrl!.isNotEmpty) 'coverUrl': coverUrl,
        'createdAt': createdAt.toIso8601String(),
      };
}
