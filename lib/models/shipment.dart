import 'shipment_status.dart';
import 'status_event.dart';

/// Поштове відправлення (основна сутність застосунку).
/// У Cloud Firestore зберігається в підколекції users/{uid}/shipments.
class Shipment {
  const Shipment({
    required this.id,
    required this.title,
    required this.trackingNumber,
    required this.carrier,
    required this.isIncoming,
    required this.status,
    required this.expectedDate,
    this.sender = '—',
    this.recipient = 'Інна Люльчак',
    this.destination = '—',
    this.sentDate = '—',
    this.cost = '—',
    this.note,
    this.photoUrl,
    this.photoPath,
    this.history = const [],
    this.createdAt,
  });

  /// Ідентифікатор документа у Firestore.
  final String id;
  final String title;
  final String trackingNumber;
  final String carrier;
  final bool isIncoming;
  final ShipmentStatus status;

  /// Дата у форматі дд.мм.рррр (або «—», якщо невідома).
  final String expectedDate;
  final String sender;
  final String recipient;
  final String destination;
  final String sentDate;
  final String cost;
  final String? note;

  /// Посилання на фото посилки або чека у хмарному сховищі (Supabase Storage).
  final String? photoUrl;

  /// Шлях до файлу в бакеті (потрібен, щоб видалити старе фото).
  final String? photoPath;

  /// Історія статусів (від найновішого до найстарішого).
  final List<StatusEvent> history;

  /// Час створення запису (для сортування «останні оновлення»).
  final DateTime? createdAt;

  String get direction => isIncoming ? 'Вхідна' : 'Вихідна';

  /// Очікувана дата як DateTime (для сортування); null, якщо не вказана.
  DateTime? get expectedDateTime => parseDate(expectedDate);

  /// Перетворює рядок «дд.мм.рррр» на DateTime.
  static DateTime? parseDate(String value) {
    final parts = value.split('.');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  /// Поля документа Firestore (id зберігається як ідентифікатор документа,
  /// службові поля createdAt / updatedAt додає репозиторій).
  Map<String, dynamic> toMap() => {
        'title': title,
        'trackingNumber': trackingNumber,
        'carrier': carrier,
        'isIncoming': isIncoming,
        'status': status.name,
        'expectedDate': expectedDate,
        'sender': sender,
        'recipient': recipient,
        'destination': destination,
        'sentDate': sentDate,
        'cost': cost,
        'note': note,
        'photoUrl': photoUrl,
        'photoPath': photoPath,
        'history': [for (final event in history) event.toMap()],
      };

  /// Створює модель з даних документа Firestore.
  factory Shipment.fromMap(String id, Map<String, dynamic> map, {DateTime? createdAt}) {
    final history = (map['history'] as List<dynamic>? ?? const [])
        .whereType<Map<dynamic, dynamic>>()
        .map((item) => StatusEvent.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    return Shipment(
      id: id,
      title: map['title'] as String? ?? 'Без назви',
      trackingNumber: map['trackingNumber'] as String? ?? '',
      carrier: map['carrier'] as String? ?? 'Інший',
      isIncoming: map['isIncoming'] as bool? ?? true,
      status: ShipmentStatus.fromName(map['status'] as String?),
      expectedDate: map['expectedDate'] as String? ?? '—',
      sender: map['sender'] as String? ?? '—',
      recipient: map['recipient'] as String? ?? '—',
      destination: map['destination'] as String? ?? '—',
      sentDate: map['sentDate'] as String? ?? '—',
      cost: map['cost'] as String? ?? '—',
      note: map['note'] as String?,
      photoUrl: map['photoUrl'] as String?,
      photoPath: map['photoPath'] as String?,
      history: history,
      createdAt: createdAt,
    );
  }

  /// Копія відправлення зі зміненими полями (об'єкти незмінні — immutable).
  Shipment copyWith({
    String? id,
    String? title,
    String? trackingNumber,
    String? carrier,
    bool? isIncoming,
    ShipmentStatus? status,
    String? expectedDate,
    String? sender,
    String? recipient,
    String? destination,
    String? sentDate,
    String? cost,
    String? note,
    String? photoUrl,
    String? photoPath,
    List<StatusEvent>? history,
  }) {
    return Shipment(
      id: id ?? this.id,
      title: title ?? this.title,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      carrier: carrier ?? this.carrier,
      isIncoming: isIncoming ?? this.isIncoming,
      status: status ?? this.status,
      expectedDate: expectedDate ?? this.expectedDate,
      sender: sender ?? this.sender,
      recipient: recipient ?? this.recipient,
      destination: destination ?? this.destination,
      sentDate: sentDate ?? this.sentDate,
      cost: cost ?? this.cost,
      note: note ?? this.note,
      photoUrl: photoUrl ?? this.photoUrl,
      photoPath: photoPath ?? this.photoPath,
      history: history ?? this.history,
      createdAt: createdAt,
    );
  }
}
