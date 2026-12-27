import 'package:intl/intl.dart';

/// Exact serialization formats verified against Spring Boot backend (Audit Section 2.4):
/// - LocalDateTime -> "yyyy-MM-dd'T'HH:mm:ss" (no Z or offset)
/// - LocalDate     -> "yyyy-MM-dd"
/// - LocalTime     -> "HH:mm:ss"
/// - Branch times  -> "HH:mm" or "HH:mm:ss"
class DateTimeUtils {
  DateTimeUtils._();

  static final DateFormat _localDateTimeFmt =
      DateFormat("yyyy-MM-dd'T'HH:mm:ss");
  static final DateFormat _localDateFmt = DateFormat('yyyy-MM-dd');
  static final DateFormat _localTimeFmt = DateFormat('HH:mm:ss');
  static final DateFormat _branchTimeFmt = DateFormat('HH:mm');
  static final DateFormat _displayDateFmt = DateFormat('EEE, dd MMM yyyy');
  static final DateFormat _displayShortDateFmt = DateFormat('dd MMM');
  static final DateFormat _displayTime12Fmt = DateFormat('hh:mm a');
  static final DateFormat _displayDateTimeFmt =
      DateFormat('dd MMM, hh:mm a');

  static String formatLocalDateTime(DateTime dt) => _localDateTimeFmt.format(dt);

  static String formatLocalDate(DateTime dt) => _localDateFmt.format(dt);

  static String formatLocalTime(int hour, int minute, [int second = 0]) {
    final dt = DateTime(2000, 1, 1, hour, minute, second);
    return _localTimeFmt.format(dt);
  }

  static String formatBranchTime(int hour, int minute) {
    final dt = DateTime(2000, 1, 1, hour, minute);
    return _branchTimeFmt.format(dt);
  }

  static DateTime? tryParseDateTime(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    final str = raw.toString().trim();
    if (str.isEmpty) return null;
    return DateTime.tryParse(str);
  }

  /// Parses "HH:mm:ss" or "HH:mm" into a normalized display string like "09:30 AM".
  static String formatTimeString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '--:--';
    final parts = raw.trim().split(':');
    if (parts.length < 2) return raw;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return raw;
    final dt = DateTime(2000, 1, 1, hour, minute);
    return _displayTime12Fmt.format(dt);
  }

  /// Parses "HH:mm:ss" or "HH:mm" into (hour, minute) or null.
  static ({int hour, int minute})? parseHourMinute(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parts = raw.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return (hour: h, minute: m);
  }

  static String normalizeToLocalTime(String raw) {
    final parsed = parseHourMinute(raw);
    if (parsed == null) return '09:00:00';
    return formatLocalTime(parsed.hour, parsed.minute);
  }

  static String normalizeToBranchTime(String raw) {
    final parsed = parseHourMinute(raw);
    if (parsed == null) return '09:00';
    return formatBranchTime(parsed.hour, parsed.minute);
  }

  static String displayDate(DateTime? dt) =>
      dt == null ? '--' : _displayDateFmt.format(dt);

  static String displayShortDate(DateTime? dt) =>
      dt == null ? '--' : _displayShortDateFmt.format(dt);

  static String displayTime(DateTime? dt) =>
      dt == null ? '--' : _displayTime12Fmt.format(dt);

  static String displayDateTime(DateTime? dt) =>
      dt == null ? '--' : _displayDateTimeFmt.format(dt);

  static String relativeTime(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return _displayShortDateFmt.format(dt);
  }

  static bool isSameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
