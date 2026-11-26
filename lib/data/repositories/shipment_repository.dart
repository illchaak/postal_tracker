import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/shipment.dart';

/// Інтерфейс репозиторію відправлень.
/// Провайдери й екрани знають лише про цей інтерфейс, тому реалізацію
/// (Cloud Firestore або дані в пам'яті для тестів) можна замінити.
abstract class ShipmentRepository {
  /// Потік посилок користувача: оновлюється автоматично після кожної зміни.
  Stream<List<Shipment>> watchShipments(String userId);

  /// Додає посилку і повертає ідентифікатор створеного документа.
  Future<String> addShipment(String userId, Shipment shipment);

  Future<void> updateShipment(String userId, Shipment shipment);

  Future<void> deleteShipment(String userId, String shipmentId);

  /// Додає кілька посилок однією операцією (тестові дані для нового акаунта).
  Future<void> addShipments(String userId, List<Shipment> shipments);
}

/// Реалізація через Cloud Firestore.
/// Структура: users/{userId}/shipments/{shipmentId}.
class FirestoreShipmentRepository implements ShipmentRepository {
  FirestoreShipmentRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _collection(String userId) =>
      _db.collection('users').doc(userId).collection('shipments');

  @override
  Stream<List<Shipment>> watchShipments(String userId) {
    return _collection(userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_fromDocument).toList());
  }

  @override
  Future<String> addShipment(String userId, Shipment shipment) async {
    final document = _collection(userId).doc(); // новий id генерує Firestore
    await document.set({
      ...shipment.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return document.id;
  }

  @override
  Future<void> updateShipment(String userId, Shipment shipment) {
    return _collection(userId).doc(shipment.id).update({
      ...shipment.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteShipment(String userId, String shipmentId) {
    return _collection(userId).doc(shipmentId).delete();
  }

  @override
  Future<void> addShipments(String userId, List<Shipment> shipments) {
    // WriteBatch: усі записи зберігаються разом або не зберігається жоден.
    final batch = _db.batch();
    final now = DateTime.now();
    for (var i = 0; i < shipments.length; i++) {
      batch.set(_collection(userId).doc(), {
        ...shipments[i].toMap(),
        // Різний час, щоб зберегти порядок списку.
        'createdAt': Timestamp.fromDate(now.subtract(Duration(seconds: i))),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return batch.commit();
  }

  Shipment _fromDocument(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    // serverTimestamp ще може бути null, поки запис не дійшов до сервера.
    final createdAt = document.data()['createdAt'];
    return Shipment.fromMap(
      document.id,
      document.data(),
      createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
    );
  }
}

/// Реалізація в пам'яті — для модульних тестів (без Firebase).
class InMemoryShipmentRepository implements ShipmentRepository {
  InMemoryShipmentRepository([List<Shipment> initial = const []]) : _items = List.of(initial);

  final List<Shipment> _items;
  final _controller = StreamController<List<Shipment>>.broadcast();
  int _nextId = 1;

  void _emit() => _controller.add(List.unmodifiable(_items));

  @override
  Stream<List<Shipment>> watchShipments(String userId) async* {
    yield List.unmodifiable(_items);
    yield* _controller.stream;
  }

  @override
  Future<String> addShipment(String userId, Shipment shipment) async {
    final id = 'local-${_nextId++}';
    _items.insert(0, shipment.copyWith(id: id));
    _emit();
    return id;
  }

  @override
  Future<void> updateShipment(String userId, Shipment shipment) async {
    final index = _items.indexWhere((item) => item.id == shipment.id);
    if (index == -1) throw StateError('Відправлення не знайдено');
    _items[index] = shipment;
    _emit();
  }

  @override
  Future<void> deleteShipment(String userId, String shipmentId) async {
    _items.removeWhere((item) => item.id == shipmentId);
    _emit();
  }

  @override
  Future<void> addShipments(String userId, List<Shipment> shipments) async {
    for (final shipment in shipments) {
      _items.add(shipment.copyWith(id: 'local-${_nextId++}'));
    }
    _emit();
  }
}
