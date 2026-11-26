import '../../core/data/mock_data.dart';
import '../../models/shipment.dart';

/// Інтерфейс репозиторію відправлень.
/// Екрани і провайдери знають лише про цей інтерфейс, тому в наступних ЛР
/// його можна буде реалізувати через Cloud Firestore без змін в інтерфейсі.
abstract class ShipmentRepository {
  Future<List<Shipment>> fetchShipments();

  Future<Shipment> addShipment(Shipment shipment);

  Future<Shipment> updateShipment(Shipment shipment);

  Future<void> deleteShipment(String id);
}

/// Тимчасова реалізація: «захардкоджені» дані з MockData, які зберігаються
/// в пам'яті. Затримка імітує запит до сервера, щоб було видно стан завантаження.
class LocalShipmentRepository implements ShipmentRepository {
  LocalShipmentRepository({this.delay = const Duration(milliseconds: 600)});

  final Duration delay;

  final List<Shipment> _items = List.of(MockData.shipments);

  @override
  Future<List<Shipment>> fetchShipments() async {
    await Future<void>.delayed(delay);
    return List.unmodifiable(_items);
  }

  @override
  Future<Shipment> addShipment(Shipment shipment) async {
    await Future<void>.delayed(delay);
    _items.insert(0, shipment);
    return shipment;
  }

  @override
  Future<Shipment> updateShipment(Shipment shipment) async {
    await Future<void>.delayed(delay);
    final index = _items.indexWhere((item) => item.id == shipment.id);
    if (index == -1) throw StateError('Відправлення не знайдено');
    _items[index] = shipment;
    return shipment;
  }

  @override
  Future<void> deleteShipment(String id) async {
    await Future<void>.delayed(delay);
    _items.removeWhere((item) => item.id == id);
  }
}
