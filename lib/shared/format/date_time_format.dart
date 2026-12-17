import 'package:intl/intl.dart';

/// 全局时间展示格式：yyyy-MM-dd HH:mm（本地时区）。
final _dateTimeFmt = DateFormat('yyyy-MM-dd HH:mm');

/// DateTime → '2026-12-17 10:30'；null → '—'。
String fmtDateTime(DateTime? t) =>
    t == null ? '—' : _dateTimeFmt.format(t.toLocal());

/// 服务端原始时间串（ISO，如 maintenanceAt）→ 同上；
/// 解析失败回显原文，null → '—'。
String fmtDateTimeRaw(String? raw) {
  if (raw == null) return '—';
  final t = DateTime.tryParse(raw);
  return t == null ? raw : fmtDateTime(t);
}
