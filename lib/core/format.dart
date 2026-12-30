const _weekdays = ['月', '火', '水', '木', '金', '土', '日'];

String formatDate(DateTime t) =>
    '${t.month}/${t.day}(${_weekdays[t.weekday - 1]})';

String formatTime(int hour, int minute) =>
    '$hour:${minute.toString().padLeft(2, '0')}';

String formatDateTime(DateTime t) =>
    '${formatDate(t)} ${formatTime(t.hour, t.minute)}';

/// e.g. `45分`, `8時間`, `1日`, `2日6時間`. Negative durations read as `0分`.
String formatDuration(Duration d) {
  if (d.isNegative) return '0分';
  if (d.inHours < 1) return '${d.inMinutes}分';
  if (d.inDays < 1) return '${d.inHours}時間';
  final hours = d.inHours % 24;
  return hours == 0 ? '${d.inDays}日' : '${d.inDays}日$hours時間';
}

String formatHours(int hours) => formatDuration(Duration(hours: hours));

/// Like [formatDuration] but rounded up, so a countdown never promises less
/// time than is left.
String formatRemaining(Duration d) {
  final minutes = (d.inSeconds / 60).ceil();
  return minutes < 60
      ? formatDuration(Duration(minutes: minutes))
      : formatDuration(Duration(hours: (minutes / 60).ceil()));
}
