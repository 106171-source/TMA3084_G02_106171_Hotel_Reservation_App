import 'package:cloud_firestore/cloud_firestore.dart';

import 'hotel_service.dart';

/// A message the screen can show when saving or loading fails.
class ServiceException implements Exception {
  ServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The four CRUD actions. The screen only knows this contract,
/// so tests can use a fake and never touch Firebase.
abstract class ServiceRepository {
  /// Emits the full list now and again after every change.
  Stream<List<HotelService>> watchAll();

  Future<void> add(HotelService service);

  Future<void> update(HotelService service);

  Future<void> delete(String id);
}

/// Stores the services in the Firestore collection `services`.
class FirestoreServiceRepository implements ServiceRepository {
  FirestoreServiceRepository({FirebaseFirestore? firestore})
    : _collection = (firestore ?? FirebaseFirestore.instance).collection(
        'services',
      );

  final CollectionReference<Map<String, dynamic>> _collection;

  @override
  Stream<List<HotelService>> watchAll() {
    return _collection
        .orderBy('title')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => HotelService.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<void> add(HotelService service) {
    return _run(() async {
      await _collection.add({
        ...service.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> update(HotelService service) {
    return _run(() => _collection.doc(service.id).update(service.toMap()));
  }

  @override
  Future<void> delete(String id) {
    return _run(() => _collection.doc(id).delete());
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseException catch (e) {
      throw ServiceException(e.message ?? 'Firestore error (${e.code}).');
    }
  }
}
