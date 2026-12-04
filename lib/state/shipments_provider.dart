import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/data/mock_data.dart';
import '../data/repositories/file_storage_repository.dart';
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
/// синхронізація з Cloud Firestore, пошук, фільтри, сортування,
/// створення, редагування і видалення.
/// Список приходить потоком (snapshots), тому зміни з'являються на всіх
/// екранах автоматично — навіть якщо їх зроблено на іншому пристрої.
class ShipmentsProvider extends ChangeNotifier {
  ShipmentsProvider(this._repository, this._storage, {FileStorageRepository? files})
      // ignore: prefer_initializing_formals
      : _files = files {
    // Вибраний вигляд і сортування зберігаються між запусками застосунку.
    _sort = ShipmentSort.values.asNameMap()[_storage.readSort()] ?? ShipmentSort.expectedDate;
    _isGridView = _storage.readGridView();
  }

  final ShipmentRepository _repository;
  final SettingsStorage _storage;
  final FileStorageRepository? _files;

  String? _userId;
  StreamSubscription<List<Shipment>>? _subscription;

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

  // ---------- Синхронізація з Firestore ----------

  /// Прив'язує список до користувача (викликається з ChangeNotifierProxyProvider,
  /// коли змінюється AuthProvider). Без notifyListeners — дані прийдуть потоком.
  void bindUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _subscription?.cancel();
    _subscription = null;
    _shipments = [];
    _status = LoadStatus.initial;
    if (userId != null) _subscribe(userId);
  }

  void _subscribe(String userId) {
    _status = LoadStatus.loading;
    _loadError = null;
    _subscription = _repository.watchShipments(userId).listen(
      (items) {
        _shipments = items;
        _status = LoadStatus.loaded;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Firestore: помилка завантаження посилок: $error');
        _status = LoadStatus.failure;
        _loadError = 'Не вдалося завантажити посилки. Перевірте інтернет і спробуйте ще раз.';
        notifyListeners();
      },
    );
  }

  /// Повторна підписка (кнопка «Спробувати ще раз» / «Оновити статуси»).
  Future<void> load({bool force = false}) async {
    final userId = _userId;
    if (userId == null) return;
    if (!force && _subscription != null && _status != LoadStatus.failure) return;
    await _subscription?.cancel();
    _subscribe(userId);
    notifyListeners();
  }

  /// Додає тестові посилки з MockData (для нового акаунта з порожнім списком).
  Future<bool> addDemoShipments() {
    return _save((userId) => _repository.addShipments(userId, MockData.shipments));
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
    return _save((userId) => _repository.addShipment(userId, shipment));
  }

  /// Оновлення посилки. Якщо фото замінили — старий файл видаляється зі сховища.
  Future<bool> update(Shipment shipment) async {
    final oldPhotoPath = byId(shipment.id)?.photoPath;
    final success = await _save((userId) => _repository.updateShipment(userId, shipment));
    if (success && oldPhotoPath != null && oldPhotoPath != shipment.photoPath) {
      _deletePhoto(oldPhotoPath);
    }
    return success;
  }

  /// Новий статус додається на початок історії.
  Future<bool> updateStatus(Shipment shipment, StatusEvent event) {
    return update(shipment.copyWith(status: event.status, history: [event, ...shipment.history]));
  }

  Future<bool> delete(String id) async {
    final photoPath = byId(id)?.photoPath;
    final success = await _save((userId) => _repository.deleteShipment(userId, id));
    if (success && photoPath != null) _deletePhoto(photoPath);
    return success;
  }

  /// Видалення фото зі сховища; помилка не заважає основній дії.
  void _deletePhoto(String path) {
    _files?.delete(path).catchError((Object _) {});
  }

  /// Прибирає стару помилку збереження (при відкритті форми чи діалогу).
  void clearSaveError() => _saveError = null;

  Future<bool> _save(Future<void> Function(String userId) action) async {
    final userId = _userId;
    if (_isSaving || userId == null) return false;
    _isSaving = true;
    _saveError = null;
    notifyListeners();

    try {
      await action(userId);
      return true;
    } catch (_) {
      _saveError = 'Не вдалося зберегти зміни. Перевірте інтернет і спробуйте ще раз.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
