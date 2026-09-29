import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/utils/initial_of.dart';

void main() {
  test('draws the first letter, upper-cased, past any spaces', () {
    expect(initialOf('  chạy sáng'), 'C');
    expect(initialOf('đọc sách'), 'Đ');
  });

  test('draws "?" for a name with no letters, which used to crash the squad list', () {
    expect(initialOf(''), '?');
    expect(initialOf('   '), '?');
  });

  test('keeps a character made of several code units whole', () {
    expect(initialOf('👨‍👩‍👧 Nhà'), '👨‍👩‍👧');
  });
}
