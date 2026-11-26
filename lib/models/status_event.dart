import 'shipment_status.dart';

/// Запис в історії статусів відправлення.
/// У Firestore зберігається як елемент масиву `history` документа посилки.
class StatusEvent {
  const StatusEvent({
    required this.status,
    required this.dateTime,
    required this.location,
    this.comment,
  });

  final ShipmentStatus status;
  final String dateTime;
  final String location;

  /// Необов'язковий коментар користувача до зміни статусу.
  final String? comment;

  Map<String, dynamic> toMap() => {
        'status': status.name,
        'dateTime': dateTime,
        'location': location,
        if (comment != null) 'comment': comment,
      };

  factory StatusEvent.fromMap(Map<String, dynamic> map) {
    return StatusEvent(
      status: ShipmentStatus.fromName(map['status'] as String?),
      dateTime: map['dateTime'] as String? ?? '—',
      location: map['location'] as String? ?? '—',
      comment: map['comment'] as String?,
    );
  }
}
