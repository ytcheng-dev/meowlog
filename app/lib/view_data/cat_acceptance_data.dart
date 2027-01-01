import '../models/cat.dart';
import '../models/feed_acceptance.dart';

// 接受度卡片（FeedAcceptanceCard）的一列：一隻貓，以及牠對這款飼料的接受度與備註
// （飼料詳細頁的畫面文件第 3 段「接受度」）
class CatAcceptanceData {
  const CatAcceptanceData({required this.cat, required this.acceptanceOptText, required this.note});

  final Cat cat;

  // 未評價時是 null
  final String? acceptanceOptText;

  // 沒有備註時是 null
  final String? note;
}

// 把貓與這款飼料的接受度組合成卡片的列。
// - cats：全部的貓（CatApi.watchList()，包括已封存的），依 catID 由小到大
// - acceptances：這款飼料的接受度（FeedAcceptanceApi.watchList(feedID:)）
//
// 列出所有未封存的貓，以及有接受度或備註的已封存的貓。未封存的在前、已封存的在後，各自依 catID 由小到大。
// 不另外排序，依賴 CatApi.watchList() 的順序。分成兩段時保留原本的順序，兩段各自就是 catID 由小到大
List<CatAcceptanceData> buildCatAcceptanceData({required List<Cat> cats, required List<FeedAcceptance> acceptances}) {
  final Map<int, FeedAcceptance> acceptanceByCatID = {
    for (final FeedAcceptance acceptance in acceptances) acceptance.catID: acceptance
  };

  final List<CatAcceptanceData> all = [
    for (final Cat cat in cats)
      CatAcceptanceData(
        cat: cat,
        acceptanceOptText: acceptanceByCatID[cat.catID]?.acceptanceOptText,
        note: acceptanceByCatID[cat.catID]?.note
      )
  ];

  // 「有接受度或備註」看欄位是不是 null，不看資料存不存在，因為清空後資料會保留（FeedAcceptanceApi 文件的快速查表）
  bool hasRecord(CatAcceptanceData data) => data.acceptanceOptText != null || data.note != null;

  return [
    ...all.where((data) => !data.cat.isArchived),
    ...all.where((data) => data.cat.isArchived && hasRecord(data))
  ];
}
