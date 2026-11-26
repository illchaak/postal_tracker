/// Форматування дат у вигляді, звичному для користувача (дд.мм.рррр).
class DateFormatter {
  DateFormatter._();

  static const List<String> _monthsShort = [
    'січ.', 'лют.', 'бер.', 'квіт.', 'трав.', 'черв.',
    'лип.', 'серп.', 'вер.', 'жовт.', 'лист.', 'груд.',
  ];

  static String _two(int value) => value.toString().padLeft(2, '0');

  /// 09.11.2026
  static String date(DateTime date) => '${_two(date.day)}.${_two(date.month)}.${date.year}';

  /// 14:05
  static String time(DateTime date) => '${_two(date.hour)}:${_two(date.minute)}';

  /// 09.11.2026, 14:05
  static String dateTime(DateTime date) => '${DateFormatter.date(date)}, ${time(date)}';

  /// Скорочена назва місяця для «календарика» на головному екрані.
  static String monthShort(DateTime date) => _monthsShort[date.month - 1];
}
