import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/converters/date_only_converter.dart';

void main() {
  group('db/converters/date_only_converter', () {
    testToSql();
    testFromSql();
  });
}

void testToSql() {
  group('toSql', () {
    test('padLeft 0', () {
      const converter = DateOnlyConverter();
      const target = '2026-01-01';

      String result = converter.toSql(DateTime(2026,1,1));
      expect(result, equals(target));
    });

    test('ignore time', () {
      const converter = DateOnlyConverter();
      const target = '2026-01-01';

      String result = converter.toSql(DateTime(2026,1,1,23,59));
      expect(result, equals(target));
    });
  });
}

void testFromSql() {
  group('fromSql', () {
    test('get DateTime', () {
      const converter = DateOnlyConverter();

      DateTime result = converter.fromSql('2026-01-01');
      expect(result, DateTime(2026,1,1));
    });

    test('output same as input', () {
      const converter = DateOnlyConverter();
      final DateTime target = DateTime(2026,1,1);

      String input = converter.toSql(target);
      DateTime output = converter.fromSql(input);

      expect(output, equals(target));
    });
  });
}