import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/models/cat.dart';
import 'package:meowlog/models/feed_acceptance.dart';
import 'package:meowlog/view_data/cat_acceptance_data.dart';

void main() {
  group('view_data/cat_acceptance_data', () {
    testListedCats();
    testOrder();
    testFields();
  });
}

// 傳入的貓依 catID 由小到大，和 CatApi.watchList() 的順序一致
Cat _cat(int catID, {bool isArchived = false}) => Cat(catID: catID, name: '貓$catID', isArchived: isArchived);

FeedAcceptance _acceptance(int catID, {String? text, String? note}) {
  return FeedAcceptance(feedAcptID: catID, feedID: 1, catID: catID, acceptanceOptText: text, note: note);
}

List<int> _catIDsOf(List<CatAcceptanceData> result) => [for (final CatAcceptanceData data in result) data.cat.catID];

void testListedCats() {
  group('列出的貓', () {
    test('沒有貓時是空列表', () {
      expect(buildCatAcceptanceData(cats: [], acceptances: []), isEmpty);
    });

    test('未封存的貓都列出，包括沒有接受度資料的', () {
      final List<CatAcceptanceData> result = buildCatAcceptanceData(
        cats: [_cat(1), _cat(2)],
        acceptances: [_acceptance(1, text: '愛吃')]
      );

      expect(_catIDsOf(result), equals([1, 2]));
    });

    test('已封存的貓有接受度或備註時列出，兩者都沒有時不列', () {
      final List<CatAcceptanceData> result = buildCatAcceptanceData(
        cats: [_cat(1, isArchived: true), _cat(2, isArchived: true), _cat(3, isArchived: true)],
        acceptances: [_acceptance(1, text: '愛吃'), _acceptance(2, note: '只吃一半')]
      );

      expect(_catIDsOf(result), equals([1, 2]));
    });

    // 清空接受度與備註後，資料保留不刪除（FeedAcceptanceApi 文件的「不刪除資料」）
    test('已封存的貓有資料、但接受度與備註都是 null 時不列', () {
      final List<CatAcceptanceData> result = buildCatAcceptanceData(
        cats: [_cat(1, isArchived: true)],
        acceptances: [_acceptance(1)]
      );

      expect(result, isEmpty);
    });
  });
}

void testOrder() {
  group('順序', () {
    test('未封存的貓在前、已封存的在後，各自依 catID 由小到大', () {
      final List<CatAcceptanceData> result = buildCatAcceptanceData(
        cats: [_cat(1, isArchived: true), _cat(2), _cat(3, isArchived: true), _cat(4)],
        acceptances: [_acceptance(1, text: '愛吃'), _acceptance(3, note: '只吃一半')]
      );

      expect(_catIDsOf(result), equals([2, 4, 1, 3]));
    });
  });
}

void testFields() {
  group('接受度與備註', () {
    test('每隻貓帶上自己的接受度與備註，沒有資料的貓都是 null', () {
      final List<CatAcceptanceData> result = buildCatAcceptanceData(
        cats: [_cat(1), _cat(2), _cat(3)],
        acceptances: [_acceptance(1, text: '愛吃', note: '吃很快'), _acceptance(3, text: '不吃')]
      );

      expect(
        [for (final CatAcceptanceData data in result) '${data.cat.catID}:${data.acceptanceOptText}:${data.note}'],
        equals(['1:愛吃:吃很快', '2:null:null', '3:不吃:null'])
      );
    });
  });
}
