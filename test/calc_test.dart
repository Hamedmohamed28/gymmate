import 'package:flutter_test/flutter_test.dart';
import 'package:gymmate/core/calc.dart';

void main() {
  test('macros scale with amount', () {
    const chicken = Macros(165, 31, 0, 3.6);
    final m = macrosForAmount(perServing: chicken, servingSize: 100, amount: 150);
    expect(m.kcal, closeTo(247.5, 1e-9));
    expect(m.protein, closeTo(46.5, 1e-9));
    expect(sumMacros([m, chicken]).kcal, closeTo(412.5, 1e-9));
  });

  test('unit conversions round-trip', () {
    expect(lbToKg(kgToLb(80)), closeTo(80, 1e-9));
    expect(inToCm(cmToIn(180)), closeTo(180, 1e-9));
    expect(toDisplay('weight', 100, true), closeTo(220.46, 0.01));
    expect(fromDisplay('body_fat', 20, true), 20);
    expect(unitOf('waist', true), 'in');
  });

  test('volume counts only completed sets with weight', () {
    final v = totalVolume(const [
      LoggedSet(weightKg: 100, reps: 5, completed: true),
      LoggedSet(weightKg: 100, reps: 5, completed: false),
      LoggedSet(weightKg: 0, reps: 20, completed: true),
    ]);
    expect(v, 500);
  });

  test('session duration subtracts paused time and never negative', () {
    final s = DateTime(2026, 1, 1, 10);
    expect(sessionDuration(s, s.add(const Duration(minutes: 60)), pausedSeconds: 300),
        const Duration(minutes: 55));
    expect(sessionDuration(s, s, pausedSeconds: 10), Duration.zero);
  });

  test('distinct days and day key', () {
    expect(dayKey(DateTime(2026, 3, 5)), '2026-03-05');
    expect(distinctDays([DateTime(2026, 3, 5, 8), DateTime(2026, 3, 5, 20), DateTime(2026, 3, 6)]), 2);
  });

  test('number parsing and validation', () {
    expect(parseNum('٧٥٫٥'), 75.5);
    expect(parseNum('80,5'), 80.5);
    expect(checkNumber('', min: 1, max: 5), NumCheck.empty);
    expect(checkNumber('', min: 1, max: 5, optional: true), NumCheck.ok);
    expect(checkNumber('abc', min: 1, max: 5), NumCheck.invalid);
    expect(checkNumber('9', min: 1, max: 5), NumCheck.outOfRange);
    expect(checkNumber('3', min: 1, max: 5), NumCheck.ok);
  });
}
