import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../constants/form_mode.dart';
import '../models/feed.dart';
import '../shared/format_util.dart';
import '../styles/layout_css.dart';
import '../view_data/end_current_feeds_option.dart';
import './date_dialog.dart';
import './option_chip_group.dart';

const String _startDateClearDisabledReason = '有結束日時不能清除開始日，請先清除結束日';

// 按 check 時交給畫面的輸入內容；品名、備註是原始文字，不在卡片裡檢查
class FeedBasicInfoInput {
  const FeedBasicInfoInput({
    required this.foodName,
    required this.startDate,
    required this.endDate,
    required this.feedGranuleOptText,
    required this.note,
    required this.endCurrentFeeds
  });

  final String foodName;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? feedGranuleOptText;
  final String note;
  // 「同時結束其他正在食用的飼料」有出現、而且有勾選
  final bool endCurrentFeeds;
}

class FeedBasicInfoCard extends StatefulWidget {
  const FeedBasicInfoCard({
    super.key,
    this.feed,
    required this.mode,
    required this.granuleOptions,
    this.currentFeeds,
    this.onEdit,
    this.onSave,
    this.onCancel,
    this.isSaving = false,
    this.foodNameFocusNode
  });

  final Feed? feed;
  final FormMode mode;
  // 照傳入的順序顯示，卡片不排序
  final List<String> granuleOptions;
  // 正在食用的飼料；讀取中或讀取失敗時是 null
  final List<Feed>? currentFeeds;
  final VoidCallback? onEdit;
  final ValueChanged<FeedBasicInfoInput>? onSave;
  final VoidCallback? onCancel;
  final bool isSaving;
  final FocusNode? foodNameFocusNode;

  @override
  State<FeedBasicInfoCard> createState() => _FeedBasicInfoCardState();
}

class _FeedBasicInfoCardState extends State<FeedBasicInfoCard> {
  late final TextEditingController _foodNameController;
  // 只負責顯示；日期的實際值存在 _startDate、_endDate
  late final TextEditingController _startDateController;
  late final TextEditingController _endDateController;
  late final TextEditingController _noteController;
  DateTime? _startDate;
  DateTime? _endDate;
  String? _feedGranuleOptText;
  // 檢視時備註的實際值；檢視時欄位沒有值會顯示「—」，不能從欄位讀回。編輯、新增時以欄位為準
  String _note = '';
  // 勾選項消失又出現時，維持上次的選擇；進入編輯或新增模式時設為勾選
  bool _isEndCurrentFeedsChecked = true;

  bool get _isInput => widget.mode != FormMode.view;

  bool get _showEndCurrentFeeds => shouldShowEndCurrentFeeds(
    mode: widget.mode,
    savedStartDate: widget.feed?.startDate,
    startDate: _startDate,
    endDate: _endDate,
    currentFeeds: widget.currentFeeds
  );

  @override
  void initState() {
    super.initState();
    final Feed? feed = widget.feed;
    _startDate = feed?.startDate;
    _endDate = feed?.endDate;
    _feedGranuleOptText = feed?.feedGranuleOptText;
    _note = feed?.note ?? '';
    _foodNameController = TextEditingController(text: feed?.foodName ?? '');
    _startDateController = TextEditingController(text: _formatDate(_startDate, widget.mode));
    _endDateController = TextEditingController(text: _formatDate(_endDate, widget.mode));
    _noteController = TextEditingController(text: _formatNote(_note, widget.mode));
  }

  @override
  void didUpdateWidget(FeedBasicInfoCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.mode == FormMode.view) {
      if (oldWidget.mode != FormMode.view) {
        // 編輯／新增 → 檢視：不讀 feed。
        // 儲存成功時，畫面切回檢視的時間點通常早於 watchView 送出新資料，
        // 這時的 feed 還是舊的，讀它會讓畫面先閃回舊值；輸入內容就是存入的值，直接沿用即可。
        // 按 close 時，_cancel 已經先還原成 feed 的資料，不需要再讀一次。
        // 這裡只把文字去掉前後空白、日期與空的備註換成顯示格式。
        _foodNameController.text = _foodNameController.text.trim();
        _note = _noteController.text.trim();
        _noteController.text = _formatNote(_note, widget.mode);
        _startDateController.text = _formatDate(_startDate, widget.mode);
        _endDateController.text = _formatDate(_endDate, widget.mode);
        return;
      }

      final Feed? oldFeed = oldWidget.feed;
      final Feed? feed = widget.feed;
      if (oldFeed?.foodName != feed?.foodName) {
        _foodNameController.text = feed?.foodName ?? '';
      }
      if (oldFeed?.startDate != feed?.startDate) {
        _setStartDate(feed?.startDate);
      }
      if (oldFeed?.endDate != feed?.endDate) {
        _setEndDate(feed?.endDate);
      }
      if (oldFeed?.feedGranuleOptText != feed?.feedGranuleOptText) {
        _feedGranuleOptText = feed?.feedGranuleOptText;
      }
      if (oldFeed?.note != feed?.note) {
        _setNote(feed?.note ?? '');
      }
      return;
    }

    // 檢視 → 編輯：日期與備註改用輸入狀態的格式，勾選項設為勾選；編輯／新增中 feed 改變則不覆蓋輸入內容
    if (oldWidget.mode == FormMode.view) {
      _startDateController.text = _formatDate(_startDate, widget.mode);
      _endDateController.text = _formatDate(_endDate, widget.mode);
      _noteController.text = _note;
      _isEndCurrentFeedsChecked = true;
    }
  }

  @override
  void dispose() {
    _foodNameController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    final ColorScheme colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  Expanded(
                    child: Text('飼料資料', style: textTheme.titleMedium)
                  ),
                  ..._buildActions(colorScheme)
                ]
              )
            ),
            const SizedBox(height: Spacing.sm),
            TextField(
              controller: _foodNameController,
              focusNode: widget.foodNameFocusNode,
              // 太長時換行，鍵盤維持單行，Enter 不換行（元件規格「輸入框」）
              maxLines: null,
              keyboardType: TextInputType.text,
              readOnly: !_isInput,
              canRequestFocus: _isInput,
              decoration: _buildDecoration(_isInput ? '品名 *' : '品名')
            ),
            const SizedBox(height: Spacing.md),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _startDateController,
                    readOnly: true,
                    canRequestFocus: false,
                    onTap: _isInput ? _pickStartDate : null,
                    decoration: _buildDecoration('開始日')
                  )
                ),
                const SizedBox(width: Spacing.md),
                Expanded(
                  child: TextField(
                    controller: _endDateController,
                    readOnly: true,
                    canRequestFocus: false,
                    // 編輯、新增時，有開始日才能填結束日；檢視模式不停用
                    enabled: !_isInput || _startDate != null,
                    onTap: _isInput ? _pickEndDate : null,
                    decoration: _buildDecoration('結束日')
                  )
                )
              ]
            ),
            if (_showEndCurrentFeeds)
              // 緊接在日期欄位下方，不留間隔；勾選框四周已有空白，和文字之間再加 sm，兩邊的距離都約 15dp。
              // CheckboxListTile 沒有 horizontalTitleGap 參數，所以用 ListTileTheme 設定
              ListTileTheme.merge(
                horizontalTitleGap: Spacing.sm,
                child: CheckboxListTile(
                  value: _isEndCurrentFeedsChecked,
                  onChanged: (value) => setState(() => _isEndCurrentFeedsChecked = value ?? false),
                  title: const Text('同時結束其他正在食用的飼料'),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact
                )
              ),
            const SizedBox(height: Spacing.md),
            // 縮排和輸入框裡的標籤與值對齊；編輯時的晶片不縮排，晶片外框和輸入框外框對齊
            Padding(
              padding: const EdgeInsetsDirectional.only(start: Spacing.lg),
              child: Text('顆粒大小', style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant))
            ),
            const SizedBox(height: Spacing.xs),
            _isInput ? _buildGranuleChips() : _buildGranuleText(textTheme, colorScheme),
            const SizedBox(height: Spacing.md),
            TextField(
              controller: _noteController,
              readOnly: !_isInput,
              canRequestFocus: _isInput,
              // 不限制行數，高度隨內容增加，檢視時完整顯示
              maxLines: null,
              decoration: _buildDecoration('備註')
            )
          ]
        )
      )
    );
  }

  List<Widget> _buildActions(ColorScheme colorScheme) {
    final Widget saveButton = IconButton(
      icon: const Icon(Icons.check),
      tooltip: '儲存',
      color: colorScheme.primary,
      onPressed: widget.isSaving || widget.onSave == null ? null : _save
    );

    return switch (widget.mode) {
      FormMode.view => [
        IconButton(
          icon: const Icon(Icons.edit),
          tooltip: '編輯',
          onPressed: widget.onEdit
        )
      ],
      FormMode.edit => [
        IconButton(
          icon: const Icon(Icons.close),
          tooltip: '取消',
          onPressed: widget.isSaving || widget.onCancel == null ? null : _cancel
        ),
        saveButton
      ],
      FormMode.create => [saveButton]
    };
  }

  Widget _buildGranuleChips() {
    return OptionChipGroup(
      options: widget.granuleOptions,
      selected: _feedGranuleOptText,
      onSelected: (text) => setState(() => _feedGranuleOptText = text)
    );
  }

  // 檢視時放一個看不見的晶片撐出高度，切換模式時下方的欄位不位移；文字疊在上面，靠左、垂直置中
  Widget _buildGranuleText(TextTheme textTheme, ColorScheme colorScheme) {
    final String text = _feedGranuleOptText ?? '—';

    return Stack(
      alignment: AlignmentDirectional.centerStart,
      children: [
        // 沒有設定 maintainSemantics，所以看不見的晶片不出現在無障礙標示；
        // 沒有設定 maintainInteractivity，所以也不能點
        Visibility(
          visible: false,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: OptionChipGroup(options: [text], selected: text)
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: Spacing.lg),
          child: Text(text, style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurface))
        )
      ]
    );
  }

  InputDecoration _buildDecoration(String label) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      // 檢視時不畫線，但仍是 outline 類型、線寬與輸入時相同（標籤浮起的位置受線寬影響），
      // 內距與標籤位置和輸入時一致；放在 enabledBorder，Material 3 才不會換成預設的外框
      enabledBorder: _isInput ? null : const OutlineInputBorder(borderSide: BorderSide(style: BorderStyle.none))
    );
  }

  // 最早不限制；最晚是今天，有結束日時是結束日。有結束日時不能清除，因為清除後結束日的欄位停用，結束日就清不掉了
  Future<void> _pickStartDate() async {
    final DateTime? endDate = _endDate;
    final DateDialogResult? result = await showDateDialog(
      context,
      initialDate: _startDate,
      isRequired: false,
      lastDate: endDate ?? _today(),
      clearDisabledReason: endDate == null ? null : _startDateClearDisabledReason
    );
    if (!mounted) return;

    switch (result) {
      case null:
        return;
      case DateDialogCleared():
        setState(() => _setStartDate(null));
      case DateDialogPicked(:final date):
        setState(() => _setStartDate(date));
    }
  }

  // 最早是開始日，最晚是今天
  Future<void> _pickEndDate() async {
    final DateDialogResult? result = await showDateDialog(
      context,
      initialDate: _endDate,
      isRequired: false,
      firstDate: _startDate,
      lastDate: _today()
    );
    if (!mounted) return;

    switch (result) {
      case null:
        return;
      case DateDialogCleared():
        setState(() => _setEndDate(null));
      case DateDialogPicked(:final date):
        setState(() => _setEndDate(date));
    }
  }

  void _setStartDate(DateTime? date) {
    _startDate = date;
    _startDateController.text = _formatDate(date, widget.mode);
  }

  void _setEndDate(DateTime? date) {
    _endDate = date;
    _endDateController.text = _formatDate(date, widget.mode);
  }

  void _setNote(String note) {
    _note = note;
    _noteController.text = _formatNote(note, widget.mode);
  }

  void _save() {
    widget.onSave!(
      FeedBasicInfoInput(
        foodName: _foodNameController.text,
        startDate: _startDate,
        endDate: _endDate,
        feedGranuleOptText: _feedGranuleOptText,
        note: _noteController.text,
        // 勾選項沒有出現時，不論勾選的狀態都不結束其他飼料
        endCurrentFeeds: _showEndCurrentFeeds && _isEndCurrentFeedsChecked
      )
    );
  }

  // 先還原成目前的資料，再通知畫面
  void _cancel() {
    final Feed? feed = widget.feed;
    setState(() {
      _foodNameController.text = feed?.foodName ?? '';
      _setStartDate(feed?.startDate);
      _setEndDate(feed?.endDate);
      _feedGranuleOptText = feed?.feedGranuleOptText;
      _setNote(feed?.note ?? '');
    });
    widget.onCancel!();
  }
}

DateTime _today() => DateUtils.dateOnly(clock.now());

// 檢視時沒有值顯示「—」，輸入時沒有值是空的
String _formatDate(DateTime? date, FormMode mode) {
  if (date == null) return mode == FormMode.view ? '—' : '';

  return formatDate(date);
}

String _formatNote(String note, FormMode mode) {
  if (note.isEmpty) return mode == FormMode.view ? '—' : '';

  return note;
}
