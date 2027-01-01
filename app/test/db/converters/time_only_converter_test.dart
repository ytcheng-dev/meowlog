import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/converters/time_only_converter.dart';

void main() {
  group('db/converters/time_only_converter', () {
    testToSql();
    testFromSql();
  });
}

void testToSql() {
  group('toSql', () {
    test('padLeft 0', () {
      const converter = TimeOnlyConverter();
      const target = '08:05';

      String result = converter.toSql(Duration(hours: 8, minutes: 5));
      expect(result, equals(target));
    });

    test('midnight', () {
      const converter = TimeOnlyConverter();
      const target = '00:00';

      String result = converter.toSql(Duration.zero);
      expect(result, equals(target));
    });

    test('ignore seconds', () {
      const converter = TimeOnlyConverter();
      const target = '23:59';

      String result = converter.toSql(Duration(hours: 23, minutes: 59, seconds: 30));
      expect(result, equals(target));
    });
  });
}

void testFromSql() {
  group('fromSql', () {
    test('get Duration', () {
      const converter = TimeOnlyConverter();

      Duration result = converter.fromSql('08:05');
      expect(result, Duration(hours: 8, minutes: 5));
    });

    test('output same as input', () {
      const converter = TimeOnlyConverter();
      const Duration target = Duration(hours: 23, minutes: 59);

      String input = converter.toSql(target);
      Duration output = converter.fromSql(input);

      expect(output, equals(target));
    });
  });
}
