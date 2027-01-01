import '../models/cat.dart';
import '../models/feed.dart';
import '../models/feed_acceptance.dart';

// 飼料卡片（FeedSummaryCard）要顯示的資料（元件規格「飼料卡片」）
class FeedSummaryData {
  const FeedSummaryData({required this.feed, required this.acceptanceGroups, required this.acceptanceNotes});

  final Feed feed;

  // 接受度區域的上段，已排好順序；空的時候不顯示接受度區域
  final List<AcceptanceGroup> acceptanceGroups;

  // 接受度區域的下段，依 catID 由小到大；空的時候不顯示下段
  final List<AcceptanceNoteLine> acceptanceNotes;
}

// 上段的一列：一種接受度，以及選了它的貓（依 catID 由小到大）
class AcceptanceGroup {
  const AcceptanceGroup({required this.acceptanceOptText, required this.cats});

  final String acceptanceOptText;
  final List<Cat> cats;
}

// 下段的一行：一隻貓與牠的接受度備註
class AcceptanceNoteLine {
  const AcceptanceNoteLine({required this.cat, required this.note});

  final Cat cat;
  final String note;
}

typedef _RatedCat = ({Cat cat, String acceptanceOptText, String? note});

// 把飼料、接受度與貓組合成卡片資料，順序和傳入的飼料相同。
// cats 是未封存的貓；接受度對應的貓不在 cats 裡時不列（元件規格「飼料卡片」只列未封存的貓）
List<FeedSummaryData> buildFeedSummaryData({
  required List<Feed> feeds,
  required List<FeedAcceptance> acceptances,
  required List<Cat> cats
}) {
  final Map<int, Cat> catByID = {
    for (final Cat cat in cats) cat.catID: cat
  };

  // 依飼料整理出已評價的貓
  final Map<int, List<_RatedCat>> ratedByFeedID = {};
  for (final FeedAcceptance acceptance in acceptances) {
    final Cat? cat = catByID[acceptance.catID];
    final String? acceptanceOptText = acceptance.acceptanceOptText;
    if (cat == null || acceptanceOptText == null) continue;

    ratedByFeedID.putIfAbsent(acceptance.feedID, () => []).add((cat: cat, acceptanceOptText: acceptanceOptText, note: acceptance.note));
  }

  return [
    for (final Feed feed in feeds)
      _buildOne(feed, ratedByFeedID[feed.feedID] ?? const [])
  ];
}

FeedSummaryData _buildOne(Feed feed, List<_RatedCat> ratedCats) {
  // 囤糧不顯示接受度，和飼料詳細頁一致
  if (feed.startDate == null) {
    return FeedSummaryData(feed: feed, acceptanceGroups: const [], acceptanceNotes: const []);
  }

  // 先依 catID 排序，之後分組與備註都照這個順序加入，組內的貓與備註列就是 catID 由小到大
  final List<_RatedCat> sorted = [...ratedCats]..sort((a, b) => a.cat.catID.compareTo(b.cat.catID));

  final Map<String, List<Cat>> catsByText = {};
  for (final _RatedCat rated in sorted) {
    catsByText.putIfAbsent(rated.acceptanceOptText, () => []).add(rated.cat);
  }

  // 貓多的在前；數量相同時，比較各組最小的 catID（組內已排序，就是第一隻）
  final List<AcceptanceGroup> groups = [
    for (final MapEntry<String, List<Cat>> entry in catsByText.entries)
      AcceptanceGroup(acceptanceOptText: entry.key, cats: entry.value)
  ]..sort((a, b) {
    final int byCount = b.cats.length.compareTo(a.cats.length);
    if (byCount != 0) return byCount;

    return a.cats.first.catID.compareTo(b.cats.first.catID);
  });

  final List<AcceptanceNoteLine> notes = [
    for (final _RatedCat rated in sorted)
      if (rated.note case final String note) AcceptanceNoteLine(cat: rated.cat, note: note)
  ];

  return FeedSummaryData(feed: feed, acceptanceGroups: groups, acceptanceNotes: notes);
}
