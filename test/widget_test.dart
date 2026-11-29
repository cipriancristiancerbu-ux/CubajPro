import 'package:cubajpro/data.dart';
import 'package:cubajpro/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('citire numere cu virgulă', () {
    expect(pn('2,5'), 2.5);
    expect(pn('1200'), 1200);
  });

  test('cubaj buștean Huber: 4 m, Ø30 cm', () {
    final v = area(30) * 4;
    expect(v, closeTo(0.2827, 0.0001));
  });

  test('cherestea 4 m × 15 cm × 2,5 cm × 10 buc = 0,15 m³', () {
    final it = Item(id: 'x', type: 'c', sp: 'Molid', u: 100, n: 10, v: 0, len: 4, w: 15, g: 2.5)..recompute();
    expect(it.v, closeTo(0.15, 1e-9));
  });

  test('greutate fag proaspăt ~980 kg/m³', () {
    expect(density('Fag', 75), closeTo(980, 1));
  });

  test('coeficient lemn de foc limitat la interval', () {
    expect(clampFactor(1, 0.9), 0.75);
    expect(clampFactor(0, 0), 0.62);
  });
}
