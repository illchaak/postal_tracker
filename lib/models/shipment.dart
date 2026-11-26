import 'shipment_status.dart';
import 'status_event.dart';

/// Поштове відправлення (основна сутність застосунку).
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
    this.history = const [],
  });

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

  /// Історія статусів (від найновішого до найстарішого).
  final List<StatusEvent> history;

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

  /// Копія відправлення зі зміненими полями (об'єкти незмінні — immutable).
  Shipment copyWith({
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
    List<StatusEvent>? history,
  }) {
    return Shipment(
      id: id,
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
      history: history ?? this.history,
    );
  }
}
