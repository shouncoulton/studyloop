import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/app_exception.dart';
import '../sync/outbox.dart';

abstract interface class RemoteDataSource {
  /// Creates or overwrites one record. Throws [AppException] on failure.
  Future<void> save(
    String userId,
    SyncEntity entity,
    String id,
    Map<String, dynamic> data,
  );
}

class FirestoreDataSource implements RemoteDataSource {
  FirestoreDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<void> save(
    String userId,
    SyncEntity entity,
    String id,
    Map<String, dynamic> data,
  ) async {
    // users/{uid}/decks, users/{uid}/cards, users/{uid}/reviews
    final doc = _firestore
        .collection('users')
        .doc(userId)
        .collection('${entity.name}s')
        .doc(id);

    try {
      // When offline, set() waits for the server, so it needs a time limit.
      await doc.set(data).timeout(const Duration(seconds: 10));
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
