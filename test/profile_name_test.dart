import 'package:errandly/models/entities.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'profile greetings and avatars handle whitespace, Unicode and empty names',
    () {
      final user = UserProfile(
        id: 'name-test',
        name: 'Initial name',
        email: 'name@example.invalid',
      );
      for (final entry in [
        ('Anna  Cruz', 'Anna', 'AC'),
        ('  Anna \t Cruz  ', 'Anna', 'AC'),
        ('Ben\nSantos', 'Ben', 'BS'),
        ('Maria', 'Maria', 'M'),
        ('', 'Friend', '?'),
        ('  \t ', 'Friend', '?'),
        ('Élodie Cruz', 'Élodie', 'ÉC'),
        ('😀 Cruz', '😀', '😀C'),
      ]) {
        user.name = entry.$1;
        expect(user.firstName, entry.$2, reason: entry.$1);
        expect(user.initials, entry.$3, reason: entry.$1);
      }
    },
  );
}
