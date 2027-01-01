import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/care_dimension_api.dart';
import '../api/feed_acceptance_api.dart';
import '../api/feed_api.dart';
import '../constants/care_category.dart';
import '../constants/care_dimension_code.dart';
import '../constants/feed_status.dart';
import '../constants/form_mode.dart';
import '../models/care_dimension.dart';
import '../models/care_dimension_option.dart';
import '../models/cat.dart';
import '../models/feed.dart';
import '../models/feed_acceptance.dart';
import '../providers/api_providers.dart';
import '../styles/layout_css.dart';
import '../view_data/cat_acceptance_data.dart';
import '../widgets/feed_acceptance_card.dart';
import '../widgets/feed_basic_info_card.dart';
import '../widgets/load_error_view.dart';
import './util/snack_bar_util.dart';

// ① 每個讀取各自一個 provider（畫面實作規範第 3 段「合併多個監看」）
final _feedViewProvider = StreamProvider.autoDispose.family<Feed, int>((ref, feedID) {
  return ref.watch(feedApiProvider).watchView(feedID);
});

// ② 面向的選項，參數是面向的 code（CareDimensionCode），顆粒大小與接受度共用。
//    要依序呼叫兩個 api，放在同一個 FutureProvider（畫面實作規範第 3 段「一次性讀取」）。
//    invalidate 時從頭執行，兩個呼叫都會重做
final _optionsProvider = FutureProvider.autoDispose.family<List<String>, String>((ref, code) async {
  final CareDimensionApi api = ref.watch(careDimensionApiProvider);
  final List<CareDimension> dimensions = await api.list(category: CareCategory.feed, code: code);
  // 面向是內建資料，一定找得到一筆。找不到時 single 拋出例外，這個 provider 就是讀取失敗
  final List<CareDimensionOption> options = await api.listOptions(dimensions.single.careDimID);
  // listOptions 已經依 sortOrder 排好，不另外排序
  return [for (final CareDimensionOption option in options) option.optText];
});

// 這款飼料的接受度
final _acceptanceListProvider = StreamProvider.autoDispose.family<List<FeedAcceptance>, int>((ref, feedID) {
  return ref.watch(feedAcceptanceApiProvider).watchList(feedID: feedID);
});

// 全部的貓，包括已封存的，因為對這款飼料有接受度或備註的已封存的貓也要列出
final _catListProvider = StreamProvider.autoDispose<List<Cat>>((ref) {
  return ref.watch(catApiProvider).watchList();
});

// 接受度卡片要顯示的內容：列出的貓，以及接受度的選項
typedef _AcceptanceContent = ({List<CatAcceptanceData> rows, List<String> options});

enum _MenuAction {
  delete        // 刪除
}

const EdgeInsets _contentPadding =EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.xxl);

// 飼料詳細頁（docs/design/screens/feed_detail/README.md）
class FeedDetailScreen extends ConsumerStatefulWidget {
  const FeedDetailScreen.view({super.key, required int this.feedID});

  const FeedDetailScreen.create({super.key}) : feedID = null;

  // 新增模式沒有 feedID
  final int? feedID;

  @override
  ConsumerState<FeedDetailScreen> createState() => _FeedDetailScreenState();
}

class _FeedDetailScreenState extends ConsumerState<FeedDetailScreen> {
  // 初始值取自建構子；新增成功後換成新飼料的 feedID 並切換成檢視模式
  late int? _feedID;
  late FormMode _mode;
  final FocusNode _foodNameFocusNode = FocusNode();
  bool _isSaving = false;

  // ③ 正在食用的飼料（畫面文件第 5 段「讀取正在食用的飼料」）。
  //    只影響「同時結束其他正在食用的飼料」，不決定整頁要顯示什麼，所以存在畫面的狀態裡，不用 FutureProvider。
  //    null 表示讀取中或讀取失敗
  List<Feed>? _currentFeeds;
  // 讀取正在食用的飼料的編號，每次發出讀取就加一。
  // 讀取是非同步的，等待結果的期間，使用者可以繼續操作（例如按 close 再按 edit），
  // 所以可能有好幾次讀取同時在進行，結果回來的順序也不一定和發出的順序相同。
  // 結果回來時，只採用最後發出的那一次，避免舊的結果蓋掉新的
  int _currentFeedsRequestID = 0;

  // 正在儲存接受度的貓（畫面文件第 5 段「評分接受度」）。
  // 儲存完成前忽略這隻貓的晶片的點擊，因為快速點兩下時，第二下會被當成取消選取送出。
  // 外觀不變，build 不讀它，所以增減時不 setState
  final Set<int> _savingAcceptanceCatIDs = {};

  @override
  void initState() {
    super.initState();
    _feedID = widget.feedID;
    _mode = _feedID == null ? FormMode.create : FormMode.view;

    // 新增模式在開啟畫面時讀取
    if (_mode == FormMode.create) unawaited(_loadCurrentFeeds());
  }

  @override
  void dispose() {
    _foodNameFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int? feedID = _feedID;

    // ④ 要讀哪些資料只由建構子決定（新增成功後換成新的 feedID），不依模式改變。
    //    有 feedID 時才讀取飼料、接受度、貓與接受度的選項，新增模式是 null。
    //    囤糧也讀取，因為儲存開始日可能讓接受度卡片出現或消失（畫面文件第 4 段）
    // 顆粒大小的選項：飼料資料卡片的晶片要顯示的選項，例如「大」「中」「小」
    final AsyncValue<List<String>> granuleOptionsAsync = ref.watch(_optionsProvider(CareDimensionCode.feedGranuleSize));
    // 這款飼料
    final AsyncValue<Feed>? feedAsync = feedID == null ? null : ref.watch(_feedViewProvider(feedID));
    // 這款飼料的接受度紀錄：每隻貓選了哪一個接受度、寫了什麼備註
    final AsyncValue<List<FeedAcceptance>>? acceptancesAsync = feedID == null ? null : ref.watch(_acceptanceListProvider(feedID));
    // 全部的貓，包括已封存的
    final AsyncValue<List<Cat>>? catsAsync = feedID == null ? null : ref.watch(_catListProvider);
    // 接受度的選項：接受度卡片的晶片要顯示的選項，例如「喜歡」「普通」
    final AsyncValue<List<String>>? acceptanceOptionsAsync = feedID == null ? null : ref.watch(_optionsProvider(CareDimensionCode.feedAcceptance));

    // ⑤ 這款飼料被刪除而仍有上一筆資料時，繼續顯示上一筆（畫面實作規範第 3 段）。
    //    watchView 送出 invalidID，接受度的監看送出 invalidFeedID。先套用它，再判斷是否讀取失敗
    final bool keepPreviousFeed = _isDeletedWithPrevious(feedAsync, FeedErrorCode.invalidID);
    final bool keepPreviousAcceptances = _isDeletedWithPrevious(acceptancesAsync, FeedAcceptanceErrorCode.invalidFeedID);

    // ⑥ 依序判斷：讀取失敗 → 讀取中 → 全部都有資料。沒有讀取的（null）不影響判斷
    final bool hasError = granuleOptionsAsync.hasError
        || (feedAsync != null && feedAsync.hasError && !keepPreviousFeed)
        || (acceptancesAsync != null && acceptancesAsync.hasError && !keepPreviousAcceptances)
        || (catsAsync != null && catsAsync.hasError)
        || (acceptanceOptionsAsync != null && acceptanceOptionsAsync.hasError);
    final bool isLoading = !granuleOptionsAsync.hasValue
        || (feedAsync != null && !feedAsync.hasValue)
        || (acceptancesAsync != null && !acceptancesAsync.hasValue)
        || (catsAsync != null && !catsAsync.hasValue)
        || (acceptanceOptionsAsync != null && !acceptanceOptionsAsync.hasValue);
    final Feed? feed = hasError ? null : feedAsync?.value;

    final Widget body;
    if (hasError) {
      body = LoadErrorView(onRetry: _retry);
    }
    else if (isLoading) {
      body = const SizedBox.shrink();
    }
    else {
      // 接受度卡片只在這款飼料已儲存的開始日不是空的時候顯示。
      // feed 是已儲存的資料，所以編輯中填上開始日、還沒儲存時也不顯示（畫面文件第 4 段）。
      // 新增模式沒有 feed，也不顯示
      // 接受度紀錄
      final List<FeedAcceptance>? acceptances = acceptancesAsync?.value;
      // 全部的貓
      final List<Cat>? cats = catsAsync?.value;
      // 接受度的選項
      final List<String>? acceptanceOptions = acceptanceOptionsAsync?.value;
      final _AcceptanceContent? acceptance = feed?.startDate != null && acceptances != null && cats != null && acceptanceOptions != null
          ? (rows: buildCatAcceptanceData(cats: cats, acceptances: acceptances), options: acceptanceOptions)
          : null;

      body = _buildContent(feed, granuleOptionsAsync.requireValue, acceptance);
    }

    // 只在檢視模式、而且顯示內容時才有選單。
    // feed 在顆粒大小的選項還在讀取時也可能有值，所以另外判斷讀取中
    final Feed? menuFeed = !hasError && !isLoading && _mode == FormMode.view ? feed : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_mode == FormMode.create ? '新增飼料' : '詳細資訊'),
        actions: [
          // 編輯、新增時隱藏，避免編輯到一半去刪除；讀取中、讀取失敗時隱藏，因為刪除確認對話框要用到品名
          if (menuFeed != null) _buildMenu(menuFeed)
        ]
      ),
      body: body
    );
  }

  Widget _buildMenu(Feed feed) {
    return PopupMenuButton<_MenuAction>(
      icon: const Icon(Icons.more_vert),
      tooltip: '更多選項',
      onSelected: (action) => _onMenuSelected(action, feed),
      itemBuilder: (context) => [
        const PopupMenuItem(value: _MenuAction.delete, child: Text('刪除'))
      ]
    );
  }

  // 這款飼料被刪除時送出的錯誤碼，而且仍有上一筆資料
  bool _isDeletedWithPrevious(AsyncValue<Object>? asyncValue, ApiErrorCode code) {
    final Object? error = asyncValue?.error;
    return asyncValue?.value != null && error is ApiException && error.code == code;
  }

  // feed 在新增模式是 null。acceptance 是 null 時不顯示接受度卡片
  Widget _buildContent(Feed? feed, List<String> granuleOptions, _AcceptanceContent? acceptance) {
    return ListView(
      padding: _contentPadding,
      children: [
        FeedBasicInfoCard(
          feed: feed,
          mode: _mode,
          granuleOptions: granuleOptions,
          currentFeeds: _currentFeeds,
          onEdit: _onEdit,
          onCancel: _onCancel,
          onSave: _onSave,
          isSaving: _isSaving,
          foodNameFocusNode: _foodNameFocusNode
        ),
        // acceptance 不是 null 時 feed 一定有值，另外判斷 feed 是為了取得 feedID
        if (feed != null && acceptance != null) ...[
          const SizedBox(height: Spacing.md),
          FeedAcceptanceCard(
            rows: acceptance.rows,
            acceptanceOptions: acceptance.options,
            // 編輯時停用，位置不變
            isEnabled: _mode == FormMode.view,
            onAcceptanceSelected: (catID, acceptanceOptText) => _onAcceptanceSelected(feed.feedID, catID, acceptanceOptText),
            onNoteSubmitted: (catID, note) => _onNoteSubmitted(feed.feedID, catID, note)
          )
        ]
      ]
    );
  }

  // ⑦ 重試時 invalidate 畫面讀取的所有 provider，不只是失敗的那一個（畫面實作規範第 3 段）
  void _retry() {
    final int? feedID = _feedID;
    if (feedID != null) {
      ref.invalidate(_feedViewProvider(feedID));
      ref.invalidate(_acceptanceListProvider(feedID));
      ref.invalidate(_catListProvider);
    }
    // 不帶參數時，family 底下的顆粒大小與接受度的選項都重新讀取
    ref.invalidate(_optionsProvider);
  }

  // 編輯模式在每次按 edit 時讀取，因為前一次儲存時，可能已經結束了其他飼料
  void _onEdit() {
    setState(() => _mode = FormMode.edit);
    unawaited(_loadCurrentFeeds());
  }

  // 欄位已由卡片還原成目前的資料
  void _onCancel() {
    FocusScope.of(context).unfocus();
    setState(() => _mode = FormMode.view);
  }

  // ⑧ 讀取正在食用的飼料。進入編輯或新增模式時呼叫
  Future<void> _loadCurrentFeeds() async {
    // 記下這次讀取的編號
    final int requestID = ++_currentFeedsRequestID;
    // 讀到之前是 null：「有其他正在食用的飼料」當成成立。
    // 呼叫的一方在同一個畫面更新裡切換模式，所以這裡不另外 setState
    _currentFeeds = null;

    final List<Feed> feeds;
    try {
      feeds = await ref.read(feedApiProvider).list(status: FeedStatus.current);
    }
    on ApiException {
      // 讀取失敗：維持 null。使用者沒有進行操作，所以不顯示 SnackBar
      return;
    }

    // 這次讀取之後又發出了新的讀取，這個結果已經過期，丟掉
    if (!mounted || requestID != _currentFeedsRequestID) return;

    setState(() => _currentFeeds = feeds);
  }

  Future<void> _onSave(FeedBasicInfoInput input) async {
    // 規則和 api 相同：去掉前後空白後不可為空字串
    if (input.foodName.trim().isEmpty) {
      showSnackBarMessage(context, '請輸入品名');
      _foodNameFocusNode.requestFocus();
      return;
    }

    setState(() => _isSaving = true);

    final FeedApi api = ref.read(feedApiProvider);
    final int? feedID = _feedID;
    int? newFeedID;

    try {
      // 先結束其他飼料，成功後再儲存這款（FeedApi 文件「同時結束其他飼料的建議呼叫順序」）。
      // 勾選項只在開始日有值時出現，所以 startDate 不是 null
      if (input.endCurrentFeeds) {
        await api.endCurrentFeeds(endDate: input.startDate!);
      }

      if (feedID == null) {
        newFeedID = await api.create(
          foodName: input.foodName,
          startDate: input.startDate,
          endDate: input.endDate,
          feedGranuleOptText: input.feedGranuleOptText,
          note: input.note
        );
      }
      else {
        // 每次都送出所有欄位；沒有值的欄位清除，因為參數是 null 時代表不修改。
        // 備註一律送出原始文字，空字串由 api 清除
        await api.update(
          feedID,
          foodName: input.foodName,
          startDate: input.startDate, clearStartDate: input.startDate == null,
          endDate: input.endDate, clearEndDate: input.endDate == null,
          feedGranuleOptText: input.feedGranuleOptText, clearFeedGranuleOptText: input.feedGranuleOptText == null,
          note: input.note
        );
      }
    }
    on ApiException {
      // 不分錯誤碼；輸入內容由卡片保留，留在原本的模式
      if (!mounted) return;

      setState(() => _isSaving = false);
      showSnackBarMessage(context, '儲存失敗，請重試');
      return;
    }

    if (!mounted) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = false;
      if (newFeedID != null) _feedID = newFeedID;
      _mode = FormMode.view;
    });
  }

  // 點未選取的晶片時 acceptanceOptText 是它的文字，點已選取的晶片時是 null。
  // 晶片顯示的是資料庫裡的值，成功後由監看更新，不另外提示
  Future<void> _onAcceptanceSelected(int feedID, int catID, String? acceptanceOptText) async {
    // 這隻貓正在儲存：忽略點擊
    if (!_savingAcceptanceCatIDs.add(catID)) return;

    final FeedAcceptanceApi api = ref.read(feedAcceptanceApiProvider);

    try {
      if (acceptanceOptText == null) {
        await api.clearAcceptance(feedID: feedID, catID: catID);
      }
      else {
        await api.setAcceptance(feedID: feedID, catID: catID, acceptanceOptText: acceptanceOptText);
      }
    }
    on ApiException {
      // 不分錯誤碼；晶片顯示的是資料庫裡的值，所以維持原本的選擇
      if (mounted) showSnackBarMessage(context, '儲存失敗，請重試');
    }
    finally {
      // 成功或失敗都移除
      _savingAcceptanceCatIDs.remove(catID);
    }
  }

  // note 是對話框的原始文字；去掉前後空白後是空字串時，由 api 刪除備註
  Future<void> _onNoteSubmitted(int feedID, int catID, String note) async {
    try {
      await ref.read(feedAcceptanceApiProvider).setNote(feedID: feedID, catID: catID, note: note);
    }
    on ApiException {
      if (mounted) showSnackBarMessage(context, '儲存失敗，請重試');
    }
  }

  void _onMenuSelected(_MenuAction action, Feed feed) {
    switch (action) {
      case _MenuAction.delete:
        _delete(feed);
    }
  }

  Future<void> _delete(Feed feed) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _buildDeleteDialog(context, feed)
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(feedApiProvider).delete(feed.feedID);
    }
    on ApiException catch (e) {
      // invalidID：這款飼料已經不存在，當作刪除成功
      if (e.code != FeedErrorCode.invalidID) {
        if (mounted) showSnackBarMessage(context, '刪除失敗，請重試');
        return;
      }
    }

    if (mounted) Navigator.of(context).pop();
  }

  Widget _buildDeleteDialog(BuildContext context, Feed feed) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text('刪除${feed.foodName}'),
      content: const Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '會一併刪除各貓的'),
            TextSpan(text: '接受度與備註', style: TextStyle(fontWeight: FontWeight.w700)),
            TextSpan(text: '，刪除後無法復原。')
          ]
        )
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('取消')
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: colorScheme.error),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('刪除')
        )
      ]
    );
  }
}
