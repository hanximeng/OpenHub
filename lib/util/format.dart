import 'package:intl/intl.dart';

import 'app_locale.dart';

/// 相对时间：与原版一致地克制，只显示到分钟/小时/天。
String formatTimeAgo(DateTime? time, {DateTime? now}) {
  if (time == null) return '';
  final DateTime n = now ?? DateTime.now();
  final Duration diff = n.difference(time.toLocal());
  final bool zh = AppLocale.zh;
  String count(int value, String zhUnit, String enUnit) =>
      zh ? '$value $zhUnit' : '$value $enUnit';
  if (diff.inSeconds < 60) return zh ? '刚刚' : 'just now';
  if (diff.inMinutes < 60) {
    return count(diff.inMinutes, '分钟前', diff.inMinutes == 1 ? 'minute ago' : 'minutes ago');
  }
  if (diff.inHours < 24) {
    return count(diff.inHours, '小时前', diff.inHours == 1 ? 'hour ago' : 'hours ago');
  }
  if (diff.inDays < 30) {
    return count(diff.inDays, '天前', diff.inDays == 1 ? 'day ago' : 'days ago');
  }
  if (zh) {
    final DateTime local = time.toLocal();
    return diff.inDays < 365
        ? '${local.month}月${local.day}日'
        : '${local.year}年${local.month}月${local.day}日';
  }
  if (diff.inDays < 365) return DateFormat('MMM d').format(time.toLocal());
  return DateFormat('MMM d, yyyy').format(time.toLocal());
}

String formatCount(int value) {
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}m';
  }
  if (value >= 1000) {
    return '${(value / 1000).toStringAsFixed(1)}k';
  }
  return '$value';
}
