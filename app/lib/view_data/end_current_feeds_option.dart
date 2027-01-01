import '../constants/form_mode.dart';
import '../models/feed.dart';

// 飼料詳細頁的「同時結束其他正在食用的飼料」要不要出現
// （docs/design/screens/feed_detail/README.md 第 5 段）。
// 由 FeedBasicInfoCard 在日期每次改變後呼叫。
//
// - savedStartDate：這款飼料已儲存的開始日，新增模式是 null
// - startDate、endDate：卡片上目前的值
// - currentFeeds：正在食用的飼料。讀取中或讀取失敗時是 null，
//   這時「有其他正在食用的飼料」當成成立，因為沒有符合的飼料時，結束其他飼料什麼都不做
bool shouldShowEndCurrentFeeds({
  required FormMode mode,
  required DateTime? savedStartDate,
  required DateTime? startDate,
  required DateTime? endDate,
  required List<Feed>? currentFeeds
}) {
  if (mode == FormMode.view) return false;

  // 開始日有值，結束日是空的
  if (startDate == null || endDate != null) return false;

  // 開始日是這次才填上的：新增，或已儲存的開始日是空的
  if (savedStartDate != null) return false;

  if (currentFeeds == null) return true;

  // 有其他正在食用的飼料，而且它的開始日不晚於這款的開始日。
  // 不需要排除這款自己：已儲存的開始日是空的，這款不在正在食用的列表裡
  final DateTime start = _dateOnly(startDate);
  return currentFeeds.any((feed) {
    final DateTime? feedStartDate = feed.startDate;
    return feedStartDate != null && !_dateOnly(feedStartDate).isAfter(start);
  });
}

// 只比較年月日
DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
