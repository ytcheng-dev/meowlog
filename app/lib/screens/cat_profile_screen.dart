import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/cat_api.dart';
import '../constants/form_mode.dart';
import '../constants/record_type.dart';
import '../models/cat.dart';
import '../providers/api_providers.dart';
import '../styles/layout_css.dart';
import '../widgets/cat_basic_info_card.dart';
import '../widgets/load_error_view.dart';
import '../widgets/record_form/quick_record_sheet.dart';
import '../widgets/status_banner.dart';
import './record_form_screen.dart';
import './util/snack_bar_util.dart';

final _catViewProvider = StreamProvider.autoDispose.family<Cat, int>((ref, catID) {
  return ref.watch(catApiProvider).watchView(catID);
});

enum _MenuAction {
  archive,      // 封存
  unarchive,    // 取消封存
  delete        // 刪除
}

const EdgeInsets _contentPadding = EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.xxl);
const double _quickRecordButtonDiameter = 56;

class CatProfileScreen extends ConsumerStatefulWidget {
  const CatProfileScreen.view({super.key, required int this.catID});

  const CatProfileScreen.create({super.key}) : catID = null;

  final int? catID;

  @override
  ConsumerState<CatProfileScreen> createState() => _CatProfileScreenState();
}

class _CatProfileScreenState extends ConsumerState<CatProfileScreen> {
  // 初始值取自建構子；新增成功後換成新貓的 catID 並切換成檢視模式
  late int? _catID;
  late FormMode _mode;
  final FocusNode _nameFocusNode = FocusNode();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _catID = widget.catID;
    _mode = _catID == null ? FormMode.create : FormMode.view;
  }

  @override
  void dispose() {
    _nameFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int? catID = _catID;

    // 新增模式沒有 catID
    if (catID == null) return _buildCreate();

    return _buildView(catID);
  }

  Widget _buildCreate() {
    return Scaffold(
      appBar: AppBar(title: const Text('新增貓咪')),
      body: ListView(
        padding: _contentPadding,
        children: [_buildCard(null)]
      )
    );
  }

  Widget _buildView(int catID) {
    final AsyncValue<Cat> catAsync = ref.watch(_catViewProvider(catID));
    final Object? error = catAsync.error;

    // watchView 送出 invalidID 而仍有上一筆資料時，繼續顯示上一筆（畫面實作規範第 3 段）
    final bool keepPrevious = catAsync.value != null
        && error is ApiException
        && error.code == CatErrorCode.invalidID;
    final bool showError = catAsync.hasError && !keepPrevious;
    final Cat? cat = showError ? null : catAsync.value;
    // 和 more_vert 選單用同一個 cat，收到 invalidID 而保留上一筆資料時也照常顯示
    final bool showQuickRecord = cat != null && _mode == FormMode.view && !cat.isArchived;

    final Widget body;
    if (showError) {
      body = LoadErrorView(onRetry: () => ref.invalidate(_catViewProvider(catID)));
    }
    else if (cat != null) {
      body = _buildContent(cat, showQuickRecord: showQuickRecord);
    }
    else {
      body = const SizedBox.shrink();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('詳細資訊'),
        actions: [
          // 編輯時隱藏，避免編輯到一半去封存或刪除
          if (cat != null && _mode == FormMode.view) _buildMenu(cat)
        ]
      ),
      body: body,
      floatingActionButton: showQuickRecord
          ? FloatingActionButton(
              shape: const CircleBorder(),
              tooltip: '快速記錄',
              onPressed: () => _onQuickRecord(catID),
              child: const Icon(Icons.add)
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat
    );
  }

  Widget _buildMenu(Cat cat) {
    return PopupMenuButton<_MenuAction>(
      icon: const Icon(Icons.more_vert),
      tooltip: '更多選項',
      onSelected: (action) => _onMenuSelected(action, cat),
      itemBuilder: (context) => [
        if (cat.isArchived)
          const PopupMenuItem(value: _MenuAction.unarchive, child: Text('取消封存'))
        else
          const PopupMenuItem(value: _MenuAction.archive, child: Text('封存')),
        const PopupMenuItem(value: _MenuAction.delete, child: Text('刪除'))
      ]
    );
  }

  Widget _buildContent(Cat cat, {required bool showQuickRecord}) {
    // 顯示「＋」時加大下方邊距，讓內容可以捲到按鈕上方；
    // 按鈕會隨系統導覽列的底部 inset 上移，邊距也加上 inset
    final EdgeInsets padding = showQuickRecord
        ? EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.lg,
            Spacing.lg,
            Spacing.lg + _quickRecordButtonDiameter + Spacing.lg + MediaQuery.viewPaddingOf(context).bottom
          )
        : _contentPadding;

    return ListView(
      padding: padding,
      children: [
        if (cat.isArchived) ...[
          const StatusBanner(icon: Icons.inventory_2, message: '已封存，不會出現在總覽'),
          const SizedBox(height: Spacing.md)
        ],
        _buildCard(cat)
      ]
    );
  }

  Widget _buildCard(Cat? cat) {
    return CatBasicInfoCard(
      cat: cat,
      mode: _mode,
      onEdit: _onEdit,
      onSave: _onSave,
      onCancel: _onCancel,
      isSaving: _isSaving,
      nameFocusNode: _nameFocusNode
    );
  }

  void _onEdit() {
    setState(() => _mode = FormMode.edit);
  }

  // 欄位已由卡片還原成目前的資料
  void _onCancel() {
    FocusScope.of(context).unfocus();
    setState(() => _mode = FormMode.view);
  }

  Future<void> _onSave(String name, DateTime? birthDate) async {
    // 規則和 api 相同：去掉前後空白後不可為空字串
    if (name.trim().isEmpty) {
      showSnackBarMessage(context, '請輸入名字');
      _nameFocusNode.requestFocus();
      return;
    }

    setState(() => _isSaving = true);

    final CatApi api = ref.read(catApiProvider);
    final int? catID = _catID;
    int? newCatID;

    try {
      if (catID == null) {
        newCatID = await api.create(name: name, birthDate: birthDate);
      }
      else {
        // 每次都送出名字；日期沒有值時清除
        await api.update(catID, name: name, birthDate: birthDate, clearBirthDate: birthDate == null);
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
      if (newCatID != null) _catID = newCatID;
      _mode = FormMode.view;
    });
  }

  // 表單不回傳結果，「已儲存」由表單顯示
  Future<void> _onQuickRecord(int catID) async {
    final RecordType? recordType = await showQuickRecordSheet(context);
    if (recordType == null || !mounted) return;

    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => RecordFormScreen(catID: catID, recordType: recordType)
    ));
  }

  void _onMenuSelected(_MenuAction action, Cat cat) {
    switch (action) {
      case _MenuAction.archive:
        _setArchived(cat, isArchived: true);
      case _MenuAction.unarchive:
        _setArchived(cat, isArchived: false);
      case _MenuAction.delete:
        _delete(cat);
    }
  }

  Future<void> _setArchived(Cat cat, {required bool isArchived}) async {
    try {
      await ref.read(catApiProvider).setArchived(cat.catID, isArchived: isArchived);
    }
    on ApiException catch (e) {
      // 已經是要設定的狀態：當作成功，畫面依監看到的資料顯示
      if (e.code == CatErrorCode.alreadyArchived || e.code == CatErrorCode.notArchived) return;
      if (!mounted) return;

      showSnackBarMessage(context, isArchived ? '封存失敗，請重試' : '取消封存失敗，請重試');
    }
  }

  Future<void> _delete(Cat cat) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _buildDeleteDialog(context, cat)
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(catApiProvider).delete(cat.catID);
    }
    on ApiException catch (e) {
      // invalidID：這隻貓已經不存在，當作刪除成功
      if (e.code != CatErrorCode.invalidID) {
        if (mounted) showSnackBarMessage(context, '刪除失敗，請重試');
        return;
      }
    }

    if (mounted) Navigator.of(context).pop();
  }

  Widget _buildDeleteDialog(BuildContext context, Cat cat) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text('刪除${cat.name}'),
      content: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '會一併刪除${cat.name}的'),
            const TextSpan(text: '所有紀錄', style: TextStyle(fontWeight: FontWeight.w700)),
            TextSpan(
              text: cat.isArchived
                  ? '，刪除後無法復原。'
                  : '，刪除後無法復原。如果只是不再記錄，可以改用封存。'
            )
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
