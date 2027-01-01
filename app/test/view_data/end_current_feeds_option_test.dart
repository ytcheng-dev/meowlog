import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/constants/form_mode.dart';
import 'package:meowlog/models/feed.dart';
import 'package:meowlog/view_data/end_current_feeds_option.dart';

void main() {
  group('view_data/end_current_feeds_option', () {
    testMode();
    testDates();
    testSavedStartDate();
    testCurrentFeeds();
  });
}

// 這款要填上的開始日
final DateTime _startDate = DateTime(2026, 10, 10);

Feed _currentFeed(int feedID, DateTime startDate) => Feed(feedID: feedID, foodName: '飼料$feedID', startDate: startDate);

// 一款開始日早於這款的正在食用的飼料
final List<Feed> _earlierFeeds = [_currentFeed(1, DateTime(2026, 10, 1))];

void testMode() {
  test('檢視模式：其他條件都成立也不出現', () {
    expect(shouldShowEndCurrentFeeds(mode: FormMode.view, savedStartDate: null, startDate: _startDate, endDate: null, currentFeeds: _earlierFeeds), isFalse);
    expect(shouldShowEndCurrentFeeds(mode: FormMode.view, savedStartDate: null, startDate: _startDate, endDate: null, currentFeeds: null), isFalse);
  });
}

void testDates() {
  test('開始日是空的：不出現', () {
    expect(shouldShowEndCurrentFeeds(mode: FormMode.create, savedStartDate: null, startDate: null, endDate: null, currentFeeds: _earlierFeeds), isFalse);
  });

  test('有結束日：不出現', () {
    expect(shouldShowEndCurrentFeeds(mode: FormMode.create, savedStartDate: null, startDate: _startDate, endDate: DateTime(2026, 10, 20), currentFeeds: _earlierFeeds), isFalse);
  });
}

void testSavedStartDate() {
  test('新增模式：出現', () {
    expect(shouldShowEndCurrentFeeds(mode: FormMode.create, savedStartDate: null, startDate: _startDate, endDate: null, currentFeeds: _earlierFeeds), isTrue);
  });

  test('編輯模式，已儲存的開始日是空的（囤糧）：出現', () {
    expect(shouldShowEndCurrentFeeds(mode: FormMode.edit, savedStartDate: null, startDate: _startDate, endDate: null, currentFeeds: _earlierFeeds), isTrue);
  });

  test('編輯模式，已儲存的開始日有值：不出現，即使改成別的日期', () {
    expect(shouldShowEndCurrentFeeds(mode: FormMode.edit, savedStartDate: DateTime(2026, 10, 5), startDate: _startDate, endDate: null, currentFeeds: _earlierFeeds), isFalse);
  });
}

void testCurrentFeeds() {
  test('沒有正在食用的飼料：不出現', () {
    expect(shouldShowEndCurrentFeeds(mode: FormMode.create, savedStartDate: null, startDate: _startDate, endDate: null, currentFeeds: []), isFalse);
  });

  test('正在食用的飼料的開始日都晚於這款：不出現', () {
    final List<Feed> laterFeeds = [_currentFeed(1, DateTime(2026, 10, 11)), _currentFeed(2, DateTime(2026, 10, 12))];
    expect(shouldShowEndCurrentFeeds(mode: FormMode.create, savedStartDate: null, startDate: _startDate, endDate: null, currentFeeds: laterFeeds), isFalse);
  });

  test('有一款的開始日和這款同一天：出現（不晚於）', () {
    final List<Feed> feeds = [_currentFeed(1, DateTime(2026, 10, 12)), _currentFeed(2, DateTime(2026, 10, 10))];
    expect(shouldShowEndCurrentFeeds(mode: FormMode.create, savedStartDate: null, startDate: _startDate, endDate: null, currentFeeds: feeds), isTrue);
  });

  test('同一天但帶有時間：只比較年月日，出現', () {
    final List<Feed> feeds = [_currentFeed(1, DateTime(2026, 10, 10, 8))];
    expect(shouldShowEndCurrentFeeds(mode: FormMode.create, savedStartDate: null, startDate: _startDate, endDate: null, currentFeeds: feeds), isTrue);
  });

  test('讀取中或讀取失敗（null）：當成有其他正在食用的飼料，出現', () {
    expect(shouldShowEndCurrentFeeds(mode: FormMode.create, savedStartDate: null, startDate: _startDate, endDate: null, currentFeeds: null), isTrue);
  });

  test('讀取中或讀取失敗（null）：其他條件不成立時仍然不出現', () {
    expect(shouldShowEndCurrentFeeds(mode: FormMode.edit, savedStartDate: DateTime(2026, 10, 5), startDate: _startDate, endDate: null, currentFeeds: null), isFalse);
  });
}
