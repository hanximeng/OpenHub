// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:openhub/util/format.dart';

void main() {
  test('formatCount 按千位缩写', () {
    expect(formatCount(999), '999');
    expect(formatCount(1500), '1.5k');
    expect(formatCount(2400000), '2.4m');
  });

  test('formatTimeAgo 输出分钟/小时/天', () {
    final DateTime now = DateTime(2026, 1, 2, 12);
    expect(
      formatTimeAgo(now.subtract(const Duration(minutes: 5)), now: now),
      '5 minutes ago',
    );
    expect(
      formatTimeAgo(now.subtract(const Duration(hours: 3)), now: now),
      '3 hours ago',
    );
    expect(
      formatTimeAgo(now.subtract(const Duration(days: 2)), now: now),
      '2 days ago',
    );
  });
}
