import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/entity/util/pagination.dart';

void main() {
  group('entity/util/pagination', () {
    testToLimitOffset();
  });
}

void testToLimitOffset() {
  group('toLimitOffset', () {
    test('pageSize null', () {
      expect(toLimitOffset(pageSize: null), isNull);
    });

    test('pageSize null, pageNo given', () {
      expect(toLimitOffset(pageNo: 3, pageSize: null), isNull);
    });

    test('pageNo null', () {
      expect(toLimitOffset(pageSize: 10), equals((limit: 10, offset: 0)));
    });

    test('pageNo 1', () {
      expect(toLimitOffset(pageNo: 1, pageSize: 10), equals((limit: 10, offset: 0)));
    });

    test('pageNo 3', () {
      expect(toLimitOffset(pageNo: 3, pageSize: 10), equals((limit: 10, offset: 20)));
    });
  });
}
