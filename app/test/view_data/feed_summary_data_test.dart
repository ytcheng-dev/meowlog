import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/models/cat.dart';
import 'package:meowlog/models/feed.dart';
import 'package:meowlog/models/feed_acceptance.dart';
import 'package:meowlog/view_data/feed_summary_data.dart';

void main() {
  group('view_data/feed_summary_data', () {
    testFeeds();
    testAcceptanceGroups();
    testAcceptanceNotes();
  });
}

final DateTime _startDate = DateTime(2026, 10, 1);

Cat _cat(int catID) => Cat(catID: catID, name: '貓$catID', isArchived: false);

Feed _feed(int feedID, {DateTime? startDate}) => Feed(feedID: feedID, foodName: '飼料$feedID', startDate: startDate);

FeedAcceptance _acceptance(int feedID, int catID, {String? text, String? note}) {
  return FeedAcceptance(feedAcptID: feedID * 100 + catID, feedID: feedID, catID: catID, acceptanceOptText: text, note: note);
}

// 分組寫成「接受度:catID,catID」，一次比對文字、貓與兩層的順序
List<String> _groupsOf(FeedSummaryData data) => [
  for (final AcceptanceGroup group in data.acceptanceGroups)
    '${group.acceptanceOptText}:${group.cats.map((cat) => cat.catID).join(',')}'
];

// 備註列寫成「catID:備註」
List<String> _notesOf(FeedSummaryData data) => [
  for (final AcceptanceNoteLine line in data.acceptanceNotes) '${line.cat.catID}:${line.note}'
];

// 一款正在食用的飼料（feedID 1），貓預設是 1～5
FeedSummaryData _buildSingle(List<FeedAcceptance> acceptances, {List<int> catIDs = const [1, 2, 3, 4, 5]}) {
  return buildFeedSummaryData(
    feeds: [_feed(1, startDate: _startDate)],
    acceptances: acceptances,
    cats: [for (final int catID in catIDs) _cat(catID)]
  ).single;
}

void testFeeds() {
  group('飼料', () {
    test('每款飼料一筆，順序和傳入的相同', () {
      final List<FeedSummaryData> result = buildFeedSummaryData(
        feeds: [_feed(3, startDate: _startDate), _feed(1, startDate: _startDate), _feed(2)],
        acceptances: [],
        cats: [_cat(1)]
      );

      expect(result.map((data) => data.feed.feedID), equals([3, 1, 2]));
    });

    // 飼料 2 是對照組：同樣的接受度，有開始日時會列出
    test('沒有開始日的飼料，接受度與備註都是空的', () {
      final List<FeedSummaryData> result = buildFeedSummaryData(
        feeds: [_feed(1), _feed(2, startDate: _startDate)],
        acceptances: [
          _acceptance(1, 1, text: '喜歡', note: 'a'),
          _acceptance(2, 1, text: '喜歡', note: 'a')
        ],
        cats: [_cat(1)]
      );

      expect(_groupsOf(result[0]), isEmpty);
      expect(_notesOf(result[0]), isEmpty);
      expect(_groupsOf(result[1]), equals(['喜歡:1']));
      expect(_notesOf(result[1]), equals(['1:a']));
    });

    test('接受度只算在自己的飼料', () {
      final List<FeedSummaryData> result = buildFeedSummaryData(
        feeds: [_feed(1, startDate: _startDate), _feed(2, startDate: _startDate)],
        acceptances: [_acceptance(2, 1, text: '不喜歡')],
        cats: [_cat(1)]
      );

      expect(_groupsOf(result[0]), isEmpty);
      expect(_groupsOf(result[1]), equals(['不喜歡:1']));
    });
  });
}

void testAcceptanceGroups() {
  group('接受度分組', () {
    test('不在 cats 裡的貓不列，牠的備註也不列', () {
      final FeedSummaryData data = _buildSingle([
        _acceptance(1, 1, text: '喜歡'),
        _acceptance(1, 2, text: '喜歡', note: 'b'),
        _acceptance(1, 3, text: '普通')
      ], catIDs: [1, 3]);

      expect(_groupsOf(data), equals(['喜歡:1', '普通:3']));
      expect(_notesOf(data), isEmpty);
    });

    test('沒有評價的貓不列', () {
      final FeedSummaryData data = _buildSingle([
        _acceptance(1, 1, text: '喜歡'),
        _acceptance(1, 2)
      ]);

      expect(_groupsOf(data), equals(['喜歡:1']));
    });

    // 傳入時「普通」在前，只照加入順序排會變紅
    test('貓多的分組在前', () {
      final FeedSummaryData data = _buildSingle([
        _acceptance(1, 1, text: '普通'),
        _acceptance(1, 2, text: '喜歡'),
        _acceptance(1, 3, text: '喜歡')
      ]);

      expect(_groupsOf(data), equals(['喜歡:2,3', '普通:1']));
    });

    // 傳入的順序刻意打亂：只照加入順序、比較最大的 catID、組內沒有排序，都會變紅
    test('數量相同時，最小的 catID 小的分組在前；組內的貓依 catID 由小到大', () {
      final FeedSummaryData data = _buildSingle([
        _acceptance(1, 4, text: '喜歡'),
        _acceptance(1, 5, text: '普通'),
        _acceptance(1, 2, text: '喜歡'),
        _acceptance(1, 1, text: '普通')
      ]);

      expect(_groupsOf(data), equals(['普通:1,5', '喜歡:2,4']));
    });
  });
}

void testAcceptanceNotes() {
  group('接受度備註', () {
    // 照分組的順序或傳入的順序列備註，都會變成 3 在前
    test('依 catID 由小到大，沒有備註的貓不列', () {
      final FeedSummaryData data = _buildSingle([
        _acceptance(1, 3, text: '喜歡', note: 'c'),
        _acceptance(1, 1, text: '普通', note: 'a'),
        _acceptance(1, 2, text: '喜歡')
      ]);

      expect(_notesOf(data), equals(['1:a', '3:c']));
    });

    test('沒有評價、只有備註的貓不列', () {
      final FeedSummaryData data = _buildSingle([
        _acceptance(1, 1, text: '喜歡', note: 'a'),
        _acceptance(1, 2, note: 'b')
      ]);

      expect(_notesOf(data), equals(['1:a']));
    });
  });
}
