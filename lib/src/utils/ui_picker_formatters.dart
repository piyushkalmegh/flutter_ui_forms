import 'package:flutter/foundation.dart';

/// Immutable time-of-day value independent of Material's `TimeOfDay`.
@immutable
class UITimeValue implements Comparable<UITimeValue> {
  const UITimeValue({required this.hour, required this.minute})
    : assert(hour >= 0 && hour <= 23, 'hour must be 0..23'),
      assert(minute >= 0 && minute <= 59, 'minute must be 0..59');

  final int hour;
  final int minute;

  int get minutesSinceMidnight => hour * 60 + minute;

  bool get isPm => hour >= 12;

  int get hour12 {
    final mod = hour % 12;
    return mod == 0 ? 12 : mod;
  }

  UITimeValue copyWith({int? hour, int? minute}) =>
      UITimeValue(hour: hour ?? this.hour, minute: minute ?? this.minute);

  @override
  int compareTo(UITimeValue other) =>
      minutesSinceMidnight.compareTo(other.minutesSinceMidnight);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UITimeValue && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// Returns 42 cells (6 rows x 7 cols) starting on [firstDayOfWeek] (1=Mon .. 7=Sun).
List<DateTime> buildMonthGrid(DateTime monthAnchor, {int firstDayOfWeek = 1}) {
  final firstOfMonth = DateTime(monthAnchor.year, monthAnchor.month, 1);
  final leadingDays = (firstOfMonth.weekday - firstDayOfWeek + 7) % 7;
  final gridStart = firstOfMonth.subtract(Duration(days: leadingDays));
  return List<DateTime>.generate(
    42,
    (i) => DateTime(gridStart.year, gridStart.month, gridStart.day + i),
  );
}

String formatIsoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String formatTime(UITimeValue time, {bool use24Hour = false}) {
  final mm = time.minute.toString().padLeft(2, '0');
  if (use24Hour) {
    final hh = time.hour.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
  final suffix = time.isPm ? 'PM' : 'AM';
  return '${time.hour12}:$mm $suffix';
}

DateTime clampDate(DateTime value, DateTime? minDate, DateTime? maxDate) {
  var d = dateOnly(value);
  if (minDate != null) {
    final minD = dateOnly(minDate);
    if (d.isBefore(minD)) d = minD;
  }
  if (maxDate != null) {
    final maxD = dateOnly(maxDate);
    if (d.isAfter(maxD)) d = maxD;
  }
  return d;
}
