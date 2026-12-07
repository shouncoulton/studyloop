import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/app_exception.dart';
import '../sync/outbox.dart';

class RemoteChanges {
  const RemoteChanges(this.records, {this.cursor});

  final List<Map<String, dynamic>> records;

  /// Server time of the newest record, in microseconds.
  final int? cursor;
}

abstract interface class RemoteDataSource {
  /// Creates or overwrites one record. Throws [AppException] on failure.
  Future<void> save(
    String userId,
    SyncEntity entity,
    String id,
    Map<String, dynamic> data,
  );

  /// Records uploaded since [cursor], or all of them if it is null.
  /// Throws [AppException] on failure.
  Future<RemoteChanges> fetch(String userId, SyncEntity entity, {int? cursor});
}

class FirestoreDataSource implements RemoteDataSource {
  FirestoreDataSource(this._firestore);

  static const _syncedAt = 'syncedAt';
  static const _timeLimit = Duration(seconds: 10);

  final FirebaseFirestore _firestore;

  // users/{uid}/decks, users/{uid}/cards, users/{uid}/reviews
  CollectionReference<Map<String, dynamic>> _collection(
          String userId, SyncEntity entity) =>
      _firestore
          .collection('users')
          .doc(userId)
          .collection('${entity.name}s');

  @override
  Future<void> save(
    String userId,
    SyncEntity entity,
    String id,
    Map<String, dynamic> data,
  ) {
    return _guard(() => _collection(userId, entity).doc(id).set({
          ...data,
          // The server's clock, so every device can ask "what is new?".
          _syncedAt: FieldValue.serverTimestamp(),
        }));
  }

  @override
  Future<RemoteChanges> fetch(
    String userId,
    SyncEntity entity, {
    int? cursor,
  }) async {
    Query<Map<String, dynamic>> query = _collection(userId, entity);
    if (cursor != null) {
      query = query.where(_syncedAt,
          isGreaterThanOrEqualTo: Timestamp.fromMicrosecondsSinceEpoch(cursor));
    }

    final snapshot = await _guard(
        () => query.get(const GetOptions(source: Source.server)));

    var newest = cursor;
    for (final doc in snapshot.docs) {
      final time = doc.data()[_syncedAt];
      if (time is Timestamp &&
          (newest == null || time.microsecondsSinceEpoch > newest)) {
        newest = time.microsecondsSinceEpoch;
      }
    }

    return RemoteChanges(
      [for (final doc in snapshot.docs) doc.data()],
      cursor: newest,
    );
  }

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      // When offline, Firestore can wait forever, so set a time limit.
      return await request().timeout(_timeLimit);
    } on TimeoutException {
      throw const AppException('The server did not respond.',
          type: ErrorType.network);
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Could not sync.',
        type: e.code == 'unavailable' ? ErrorType.network : ErrorType.server,
        code: e.code,
      );
    }
  }
}
