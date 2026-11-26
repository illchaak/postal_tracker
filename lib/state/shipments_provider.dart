import 'package:flutter/foundation.dart';

import '../data/repositories/shipment_repository.dart';
import '../data/services/settings_storage.dart';
import '../models/shipment.dart';
import '../models/shipment_status.dart';
import '../models/status_event.dart';

/// Стан завантаження списку.
enum LoadStatus { initial, loading, loaded, failure }

/// Варіанти сортування списку посилок.
enum ShipmentSort {
  expectedDate('Спочатку новіші'),
  title('За назвою'),
  status('За статусом');

  const ShipmentSort(this.label);

  final String label;
}

/// Модель стану списку відправлень (Provider + ChangeNotifier):
/// завантаження, пошук, фільтри, сортування, створення, редагування і видалення.
class ShipmentsProvider extends ChangeNotifier {
  ShipmentsProvider(this._repository, this._storage) {
    // Вибраний вигляд і сортування зберігаються між запусками застосунку.
    _sort = ShipmentSort.values.asNameMap()[_storage.readSort()] ?? ShipmentSort.expectedDate;
    _isGridView = _storage.readGridView();
  }

  final ShipmentRepository _repository;
  final SettingsStorage _storage;

  List<Shipment> _shipments = [];
  LoadStatus _status = LoadStatus.initial;
  String? _loadError;
  bool _isSaving = false;
  String? _saveError;

  String _query = '';
  ShipmentStatus? _statusFilter;
  bool? _incomingFilter; // null — усі, true — вхідні, false — вихідні
  String? _carrierFilter;
  late ShipmentSort _sort;
  late bool _isGridView;

  // ---------- Геттери стану ----------

  List<Shipment> get all => List.unmodifiable(_shipments);
  LoadStatus get status => _status;
  bool get isLoading => _status == LoadStatus.initial || _status == LoadStatus.loading;
  String? get loadError => _loadError;
  bool get isSaving => _isSaving;
  String? get saveError => _saveError;

  String get query => _query;
  ShipmentStatus? get statusFilter => _statusFilter;
  bool? get incomingFilter => _incomingFilter;
  String? get carrierFilter => _carrierFilter;
  ShipmentSort get sort => _sort;
  bool get isGridView => _isGridView;

  bool get hasFilters =>
      _query.isNotEmpty || _statusFilter != null || _incomingFilter != null || _carrierFilter != null;

  /// Список після пошуку, фільтрації та сортування — його показує екран.
  List<Shipment> get visibleShipments {
    final query = _query.trim().toLowerCase();
    final result = _shipments.where((s) {
      final matchesQuery = query.isEmpty ||
          s.title.toLowerCase().contains(query) ||
          s.trackingNumber.toLowerCase().contains(query);
      final matchesStatus = _statusFilter == null || s.status == _statusFilter;
      final matchesDirection = _incomingFilter == null || s.isIncoming == _incomingFilter;
      final matchesCarrier = _carrierFilter == null || s.carrier == _carrierFilter;
      return matchesQuery && matchesStatus && matchesDirection && matchesCarrier;
    }).toList();

    switch (_sort) {
      case ShipmentSort.expectedDate:
        // Пізніші очікувані дати — першими, посилки без дати — в кінці.
        result.sort((a, b) {
          final da = a.expectedDateTime, db = b.expectedDateTime;
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return db.compareTo(da);
        });
      case ShipmentSort.title:
        result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case ShipmentSort.status:
        result.sort((a, b) => a.status.index.compareTo(b.status.index));
    }
    return result;
  }

  // Дані для головного екрана.
  int get activeCount => _shipments.where((s) => s.status.isActive).length;

  int countByStatus(ShipmentStatus status) => _shipments.where((s) => s.status == status).length;

  List<Shipment> get recent => _shipments.take(5).toList();

  /// Найближчі очікувані доставки (активні посилки з датою).
  List<Shipment> get upcoming {
    final items = _shipments.where((s) => s.status.isActive && s.expectedDateTime != null).toList()
      ..sort((a, b) => a.expectedDateTime!.compareTo(b.expectedDateTime!));
    return items.take(3).toList();
  }

  Shipment? byId(String id) {
    for (final shipment in _shipments) {
      if (shipment.id == id) return shipment;
    }
    return null;
  }

  /// Чи вже є посилка з таким номером ТТН (крім [exceptId] під час редагування).
  bool isTrackingNumberTaken(String number, {String? exceptId}) {
    final value = number.trim().toLowerCase();
    return _shipments.any((s) => s.id != exceptId && s.trackingNumber.toLowerCase() == value);
  }

  // ---------- Завантаження ----------

  Future<void> load({bool force = false}) async {
    if (_status == LoadStatus.loading) return;
    if (!force && _status == LoadStatus.loaded) return;

    _status = LoadStatus.loading;
    _loadError = null;
    notifyListeners();

    try {
      _shipments = List.of(await _repository.fetchShipments());
      _status = LoadStatus.loaded;
    } catch (_) {
      _status = LoadStatus.failure;
      _loadError = 'Не вдалося завантажити посилки. Спробуйте ще раз.';
    }
    notifyListeners();
  }

  // ---------- Пошук, фільтри, сортування, вигляд ----------

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setStatusFilter(ShipmentStatus? value) {
    _statusFilter = value;
    notifyListeners();
  }

  void setIncomingFilter(bool? value) {
    _incomingFilter = value;
    notifyListeners();
  }

  void setCarrierFilter(String? value) {
    _carrierFilter = value;
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _statusFilter = null;
    _incomingFilter = null;
    _carrierFilter = null;
    notifyListeners();
  }

  void setSort(ShipmentSort value) {
    _sort = value;
    _storage.saveSort(value.name);
    notifyListeners();
  }

  void setGridView(bool value) {
    _isGridView = value;
    _storage.saveGridView(value);
    notifyListeners();
  }

  // ---------- Створення, редагування, видалення ----------

  Future<bool> add(Shipment shipment) {
    return _save(() async {
      final saved = await _repository.addShipment(shipment);
      _shipments.insert(0, saved);
    });
  }

  Future<bool> update(Shipment shipment) {
    return _save(() async {
      final saved = await _repository.updateShipment(shipment);
      final index = _shipments.indexWhere((s) => s.id == saved.id);
      if (index != -1) _shipments[index] = saved;
    });
  }

  /// Новий статус додається на початок історії.
  Future<bool> updateStatus(Shipment shipment, StatusEvent event) {
    return update(shipment.copyWith(status: event.status, history: [event, ...shipment.history]));
  }

  Future<bool> delete(String id) {
    return _save(() async {
      await _repository.deleteShipment(id);
      _shipments.removeWhere((s) => s.id == id);
    });
  }

  /// Прибирає стару помилку збереження (при відкритті форми чи діалогу).
  void clearSaveError() => _saveError = null;

  /// Унікальний ідентифікатор для нової посилки.
  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<bool> _save(Future<void> Function() action) async {
    if (_isSaving) return false;
    _isSaving = true;
    _saveError = null;
    notifyListeners();

    try {
      await action();
      return true;
    } catch (_) {
      _saveError = 'Не вдалося зберегти зміни. Спробуйте ще раз.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
