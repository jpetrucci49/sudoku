import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/ui/format.dart';

void main() {
  test('formatElapsed shows m:ss under an hour', () {
    expect(formatElapsed(Duration.zero), '0:00');
    expect(formatElapsed(const Duration(seconds: 7)), '0:07');
    expect(formatElapsed(const Duration(minutes: 12, seconds: 5)), '12:05');
    expect(formatElapsed(const Duration(minutes: 59, seconds: 59)), '59:59');
  });

  test('formatElapsed shows h:mm:ss from an hour on', () {
    expect(formatElapsed(const Duration(hours: 1)), '1:00:00');
    expect(
      formatElapsed(const Duration(hours: 2, minutes: 3, seconds: 4)),
      '2:03:04',
    );
  });
}
