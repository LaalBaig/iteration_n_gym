import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';

void main() {
  test('formatWeight drops needless decimals', () {
    expect(
      [0, 60, 100.0, 22.5, 1.25, 10.05].map(formatWeight),
      ['0', '60', '100', '22.5', '1.25', '10.05'],
    );
  });

  test('parseWeight accepts a point, a comma and half-typed values', () {
    expect(['', '.', '60', '22.', '22.5', '1,25', '.5'].map(parseWeight), [0, 0, 60, 22, 22.5, 1.25, 0.5]);
  });

  test('parseBodyweight accepts a point and a comma, and no weight is null', () {
    expect(
      ['78', '78.5', '78,5', '78,', '', '.', ',', '0'].map(parseBodyweight),
      [78, 78.5, 78.5, 78, null, null, null, null],
    );
  });

  test('setWeight reads whole numbers from older data and decimals', () {
    expect(setWeight({'weight': 60}), 60.0);
    expect(setWeight({'weight': 22.5}), 22.5);
    expect(setWeight({}), 0);
  });
}
