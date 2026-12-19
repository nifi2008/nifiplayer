/// نمایش زمان به صورت m:ss یا h:mm:ss
String formatDuration(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');

  final hours = d.inHours;
  final minutes = d.inMinutes.remainder(60);
  final seconds = d.inSeconds.remainder(60);

  if (hours > 0) {
    return '$hours:${two(minutes)}:${two(seconds)}';
  }
  return '${d.inMinutes}:${two(seconds)}';
}

/// مقادیر خالی یا `<unknown>` (که MediaStore برای تگ‌های ناشناس می‌دهد)
/// را به null تبدیل می‌کند.
String? cleanTag(String? value) {
  final v = value?.trim();
  if (v == null || v.isEmpty || v == '<unknown>') return null;
  return v;
}
