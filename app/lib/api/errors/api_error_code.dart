import '../../constants/weight_limit.dart';

abstract interface class ApiErrorCode {
  String get message;
}

enum CommonErrorCode implements ApiErrorCode {
  internal('後端處理失敗'),
  noFieldToUpdate('缺少目標資料的更新內容'),
  invalidPagination('pageSize、pageNo 必須大於等於 1；指定 pageNo 時必須指定 pageSize'),
  invalidRange('區間條件的 From 不可大於 To');

  const CommonErrorCode(this.message);
  
  @override
  final String message;
}

enum CatErrorCode implements ApiErrorCode {
  invalidID('catID 必須大於等於 1，且這筆資料必須存在'),
  invalidName('name 去掉前後空白後不可是空字串'),
  birthDateConflict('不可同時指定 birthDate 和 clearBirthDate: true'),
  alreadyArchived('這隻貓已經是封存狀態，不可再封存'),
  notArchived('這隻貓不是封存狀態，不可取消封存');

  const CatErrorCode(this.message);

  @override
  final String message;
}

enum SyncErrorCode implements ApiErrorCode {
  notSignedIn('必須先登入'),
  alreadySignedIn('已登入時不可再登入，要換帳號請先登出'),
  signInCanceled('使用者取消了登入（關掉帳號選擇畫面，或拒絕 Drive 授權）'),
  network('沒有網路，無法連線到雲端'),
  reauthRequired('登入已失效，必須先登出再重新登入'),
  newerVersion('雲端備份是較新版本的 App 建立的，必須先更新 App'),
  comparisonOutdated('呼叫 compareWithCloud 之後雲端或本機已經改變，必須重新呼叫 compareWithCloud');

  const SyncErrorCode(this.message);

  @override
  final String message;
}

enum FeedErrorCode implements ApiErrorCode {
  invalidID('feedID 必須大於等於 1，且這筆資料必須存在'),
  invalidFoodName('foodName 去掉前後空白後不可是空字串'),
  invalidStartDate('startDate 不可是未來的日期'),
  invalidEndDate('endDate 不可是未來的日期。create、update 另外要求 endDate 不可早於 startDate，有 endDate 時必須有 startDate，update 以修改後的值判斷'),
  startDateConflict('不可同時指定 startDate 和 clearStartDate: true'),
  endDateConflict('不可同時指定 endDate 和 clearEndDate: true'),
  feedGranuleOptTextConflict('不可同時指定 feedGranuleOptText 和 clearFeedGranuleOptText: true'),
  noteConflict('不可同時指定 note 和 clearNote: true');

  const FeedErrorCode(this.message);

  @override
  final String message;
}

enum FeedAcceptanceErrorCode implements ApiErrorCode {
  invalidFeedID('feedID 必須大於等於 1，且這款飼料必須存在'),
  invalidCatID('catID 必須大於等於 1，且這隻貓必須存在'),
  invalidAcceptanceOptText('acceptanceOptText 去掉前後空白後不可是空字串'),
  notRated('這隻貓對這款飼料還沒有評價，不可清除');

  const FeedAcceptanceErrorCode(this.message);

  @override
  final String message;
}

enum CareDimensionErrorCode implements ApiErrorCode {
  invalidID('careDimID 必須大於等於 1，且這筆資料必須存在');

  const CareDimensionErrorCode(this.message);

  @override
  final String message;
}

enum SymptomRecordErrorCode implements ApiErrorCode {
  invalidCatID('catID 必須大於等於 1，且這隻貓必須存在'),
  invalidEventDate('eventDate 不可是未來的日期'),
  catAlreadyArchived('這隻貓已經是封存狀態，不可新增紀錄');

  const SymptomRecordErrorCode(this.message);

  @override
  final String message;
}

enum WeightRecordErrorCode implements ApiErrorCode {
  invalidCatID('catID 必須大於等於 1，且這隻貓必須存在'),
  invalidEventDate('eventDate 不可是未來的日期'),
  invalidWeightInGrams('weightInGrams 必須大於 0，且不超過 ${WeightLimit.maxWeightInGrams}'),
  catAlreadyArchived('這隻貓已經是封存狀態，不可新增紀錄');

  const WeightRecordErrorCode(this.message);

  @override
  final String message;
}