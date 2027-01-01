import 'package:flutter/material.dart';

import '../constants/form_mode.dart';
import '../models/cat.dart';
import '../shared/format_util.dart';
import '../styles/layout_css.dart';
import './cat_avatar.dart';
import './date_dialog.dart';

class CatBasicInfoCard extends StatefulWidget {
  const CatBasicInfoCard({
    super.key,
    this.cat,
    required this.mode,
    this.onEdit,
    this.onSave,
    this.onCancel,
    this.isSaving = false,
    this.nameFocusNode
  });

  final Cat? cat;
  final FormMode mode;
  final VoidCallback? onEdit;
  final void Function(String name, DateTime? birthDate)? onSave;
  final VoidCallback? onCancel;
  final bool isSaving;
  final FocusNode? nameFocusNode;

  @override
  State<CatBasicInfoCard> createState() => _CatBasicInfoCardState();
}

class _CatBasicInfoCardState extends State<CatBasicInfoCard> {
  late final TextEditingController _nameController;
  // 只負責顯示；日期的實際值存在 _birthDate
  late final TextEditingController _birthDateController;
  DateTime? _birthDate;

  bool get _isInput => widget.mode != FormMode.view;

  @override
  void initState() {
    super.initState();
    _birthDate = widget.cat?.birthDate;
    _nameController = TextEditingController(text: widget.cat?.name ?? '');
    _birthDateController = TextEditingController(text: _formatDate(_birthDate, widget.mode));
  }

  @override
  void didUpdateWidget(CatBasicInfoCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.mode == FormMode.view) {
      if (oldWidget.mode != FormMode.view) {
        // 編輯／新增 → 檢視：不讀 cat。
        // 儲存成功時，畫面切回檢視的時間點通常早於 watchView 送出新資料，
        // 這時的 cat 還是舊的，讀它會讓畫面先閃回舊值；輸入內容就是存入的值，直接沿用即可。
        // 按 close 時，_cancel 已經先還原成 cat 的資料，不需要再讀一次。
        // 這裡只把名字去掉前後空白、日期換成顯示格式。
        _nameController.text = _nameController.text.trim();
        _birthDateController.text = _formatDate(_birthDate, widget.mode);
        return;
      }

      if (oldWidget.cat?.name != widget.cat?.name) {
        _nameController.text = widget.cat?.name ?? '';
      }
      if (oldWidget.cat?.birthDate != widget.cat?.birthDate) {
        _setBirthDate(widget.cat?.birthDate);
      }
      return;
    }

    // 檢視 → 編輯：日期改用輸入狀態的格式；編輯／新增中 cat 改變則不覆蓋輸入內容
    if (oldWidget.mode == FormMode.view) {
      _birthDateController.text = _formatDate(_birthDate, widget.mode);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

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
                    child: Text('基本資料', style: textTheme.titleMedium)
                  ),
                  ..._buildActions(Theme.of(context).colorScheme)
                ]
              )
            ),
            const SizedBox(height: Spacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CatAvatar(diameter: 80),
                const SizedBox(width: Spacing.md),
                Expanded(
                  child: Column(
                    children: [
                      TextField(
                        controller: _nameController,
                        focusNode: widget.nameFocusNode,
                        // 太長時換行，鍵盤維持單行，Enter 不換行（元件規格「輸入框」）
                        maxLines: null,
                        keyboardType: TextInputType.text,
                        readOnly: !_isInput,
                        canRequestFocus: _isInput,
                        decoration: _buildDecoration(_isInput ? '名字 *' : '名字')
                      ),
                      const SizedBox(height: Spacing.md),
                      TextField(
                        controller: _birthDateController,
                        readOnly: true,
                        canRequestFocus: false,
                        onTap: _isInput ? _pickBirthDate : null,
                        decoration: _buildDecoration('生日／領養日')
                      )
                    ]
                  )
                )
              ]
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

  InputDecoration _buildDecoration(String label) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      // 檢視時不畫線，但仍是 outline 類型、線寬與輸入時相同（標籤浮起的位置受線寬影響），
      // 內距與標籤位置和輸入時一致；放在 enabledBorder，Material 3 才不會換成預設的外框
      enabledBorder: _isInput ? null : const OutlineInputBorder(borderSide: BorderSide(style: BorderStyle.none))
    );
  }

  Future<void> _pickBirthDate() async {
    final DateDialogResult? result = await showDateDialog(context, initialDate: _birthDate, isRequired: false);
    if (!mounted) return;

    switch (result) {
      case null:
        return;
      case DateDialogCleared():
        _setBirthDate(null);
      case DateDialogPicked(:final date):
        _setBirthDate(date);
    }
  }

  void _setBirthDate(DateTime? date) {
    _birthDate = date;
    _birthDateController.text = _formatDate(date, widget.mode);
  }

  // 名字傳原始文字，不在卡片裡檢查
  void _save() {
    widget.onSave!(_nameController.text, _birthDate);
  }

  // 先還原成目前的資料，再通知畫面
  void _cancel() {
    _nameController.text = widget.cat?.name ?? '';
    _setBirthDate(widget.cat?.birthDate);
    widget.onCancel!();
  }
}

// 檢視時沒有值顯示「—」，輸入時沒有值是空的
String _formatDate(DateTime? date, FormMode mode) {
  if (date == null) return mode == FormMode.view ? '—' : '';

  return formatDate(date);
}
