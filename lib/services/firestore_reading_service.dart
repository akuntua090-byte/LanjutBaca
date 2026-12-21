import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_notification.dart';
import '../models/reading_entry.dart';

abstract class ReadingRemoteService {
  Stream<List<ReadingEntry>> watchReadingList(String uid);
  Future<void> upsertEntry(String uid, ReadingEntry entry);
  Future<void> deleteEntry(String uid, String bookId);
  Future<List<ReadingEntry>> fetchAllEntries(String uid);

  Stream<List<AppNotification>> watchNotifications(String uid);
  Future<void> saveNotification(String uid, AppNotification notification);
  Future<void> markAllNotificationsRead(String uid);

  Future<void> saveUserProfile({
    required String uid,
    required String email,
    String? displayName,
    String? fcmToken,
    bool? readingReminderEnabled,
  });
}

class FirestoreReadingService implements ReadingRemoteService {
  FirestoreReadingService({
    FirebaseFirestore? firestore,
    this.operationTimeout = const Duration(seconds: 12),
    // ignore: prefer_initializing_formals
  }) : _firestore = firestore;

  final FirebaseFirestore? _firestore;
  final Duration operationTimeout;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _readingCol(String uid) =>
      _db.collection('users').doc(uid).collection('reading_list');

  CollectionReference<Map<String, dynamic>> _notifCol(String uid) =>
      _db.collection('users').doc(uid).collection('notifications');

  @override
  Stream<List<ReadingEntry>> watchReadingList(String uid) {
    return _readingCol(uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ReadingEntry.fromJson(doc.data(), id: doc.id))
              .toList(),
        );
  }

  @override
  Future<void> upsertEntry(String uid, ReadingEntry entry) async {
    await _readingCol(uid)
        .doc(entry.bookId)
        .set(entry.toJson())
        .timeout(operationTimeout);
  }

  @override
  Future<void> deleteEntry(String uid, String bookId) async {
    await _readingCol(uid).doc(bookId).delete().timeout(operationTimeout);
  }

  @override
  Future<List<ReadingEntry>> fetchAllEntries(String uid) async {
    final snapshot = await _readingCol(uid)
        .orderBy('updatedAt', descending: true)
        .get()
        .timeout(operationTimeout);
    return snapshot.docs
        .map((doc) => ReadingEntry.fromJson(doc.data(), id: doc.id))
        .toList();
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String uid) {
    return _notifCol(uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AppNotification.fromJson(doc.data(), id: doc.id))
              .toList(),
        );
  }

  @override
  Future<void> saveNotification(
    String uid,
    AppNotification notification,
  ) async {
    await _notifCol(uid)
        .doc(notification.id)
        .set(notification.toJson())
        .timeout(operationTimeout);
  }

  @override
  Future<void> markAllNotificationsRead(String uid) async {
    final snapshot = await _notifCol(uid)
        .where('isRead', isEqualTo: false)
        .get()
        .timeout(operationTimeout);
    if (snapshot.docs.isEmpty) return;

    final batch = _db.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit().timeout(operationTimeout);
  }

  @override
  Future<void> saveUserProfile({
    required String uid,
    required String email,
    String? displayName,
    String? fcmToken,
    bool? readingReminderEnabled,
  }) async {
    final payload = <String, dynamic>{
      'email': email.trim(),
      if (displayName != null && displayName.trim().isNotEmpty)
        'displayName': displayName.trim(),
      if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
      'readingReminderEnabled': ?readingReminderEnabled,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    // Full overwrite prevents legacy fields from earlier apps from violating
    // strict hasOnlyAllowedFields security rules.
    await _db
        .collection('users')
        .doc(uid)
        .set(payload)
        .timeout(operationTimeout);
  }
}
