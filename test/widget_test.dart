import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:postal_tracker/core/utils/validators.dart';
import 'package:postal_tracker/data/repositories/shipment_repository.dart';
import 'package:postal_tracker/data/services/settings_storage.dart';
import 'package:postal_tracker/models/shipment.dart';
import 'package:postal_tracker/models/shipment_status.dart';
import 'package:postal_tracker/models/status_event.dart';
import 'package:postal_tracker/state/shipments_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Модульні тести правил валідації та стану списку посилок (ShipmentsProvider).
void main() {
  group('Validators.email', () {
    test('порожнє поле — помилка', () {
      expect(Validators.email(''), isNotNull);
    });
    test('пошта без @ — помилка', () {
      expect(Validators.email('inna.gmail.com'), isNotNull);
    });
    test('правильна пошта — без помилки', () {
      expect(Validators.email('inna@gmail.com'), isNull);
    });
  });

  group('Validators.newPassword', () {
    test('короткий пароль — помилка', () {
      expect(Validators.newPassword('abc12'), isNotNull);
    });
    test('пароль без цифр — помилка', () {
      expect(Validators.newPassword('abcdefgh'), isNotNull);
    });
    test('правильний пароль — без помилки', () {
      expect(Validators.newPassword('parcel2026'), isNull);
    });
  });

  test('паролі мають збігатися', () {
    final controller = TextEditingController(text: 'parcel2026');
    final validator = Validators.confirmPassword(controller);
    expect(validator('other2026'), 'Паролі не збігаються');
    expect(validator('parcel2026'), isNull);
  });

  test('телефон: порожній дозволено, короткий — помилка', () {
    expect(Validators.phone(''), isNull);
    expect(Validators.phone('+380 67'), isNotNull);
    expect(Validators.phone('+380 67 123 45 67'), isNull);
  });

  group('ShipmentsProvider', () {
    late ShipmentsProvider provider;

    setUp(() async {
      // Тестове (порожнє) сховище SharedPreferences у пам'яті.
      SharedPreferences.setMockInitialValues({});
      final storage = await SettingsStorage.create();
      provider = ShipmentsProvider(LocalShipmentRepository(delay: Duration.zero), storage);
      await provider.load();
    });

    test('завантажує захардкоджені посилки', () {
      expect(provider.status, LoadStatus.loaded);
      expect(provider.all, hasLength(7));
    });

    test('пошук і фільтр за статусом', () {
      provider.setQuery('книги');
      expect(provider.visibleShipments.single.title, 'Книги для навчання');

      provider.clearFilters();
      provider.setStatusFilter(ShipmentStatus.received);
      expect(provider.visibleShipments.every((s) => s.status == ShipmentStatus.received), isTrue);
    });

    test('додавання, оновлення статусу і видалення', () async {
      const shipment = Shipment(
        id: 'test',
        title: 'Тестова посилка',
        trackingNumber: '20450000000001',
        carrier: 'Нова пошта',
        isIncoming: true,
        status: ShipmentStatus.created,
        expectedDate: '20.11.2026',
      );

      expect(await provider.add(shipment), isTrue);
      expect(provider.all.first.id, 'test');
      expect(provider.isTrackingNumberTaken('20450000000001'), isTrue);

      const event = StatusEvent(status: ShipmentStatus.inTransit, dateTime: '10.11.2026, 10:00', location: 'Львів');
      await provider.updateStatus(provider.byId('test')!, event);
      expect(provider.byId('test')!.status, ShipmentStatus.inTransit);
      expect(provider.byId('test')!.history.first.location, 'Львів');

      await provider.delete('test');
      expect(provider.byId('test'), isNull);
    });
  });
}
