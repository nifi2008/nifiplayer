import 'package:flutter_test/flutter_test.dart';
import 'package:nifiplayer/core/format.dart';

void main() {
  group('formatDuration', () {
    test('minutes and seconds', () {
      expect(formatDuration(const Duration(minutes: 3, seconds: 5)), '3:05');
    });
    test('hours', () {
      expect(
        formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '1:02:03',
      );
    });
    test('zero', () {
      expect(formatDuration(Duration.zero), '0:00');
    });
  });

  group('cleanTag', () {
    test('placeholder from MediaStore becomes null', () {
      expect(cleanTag('<unknown>'), isNull);
    });
    test('trims whitespace', () {
      expect(cleanTag('  Artist  '), 'Artist');
    });
    test('empty becomes null', () {
      expect(cleanTag('   '), isNull);
    });
  });
}
