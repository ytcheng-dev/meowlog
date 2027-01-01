import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/symptom_record_api.dart';
import '../api/weight_record_api.dart';
import '../constants/record_type.dart';
import '../constants/symptom_type.dart';
import '../models/cat.dart';
import '../providers/api_providers.dart';
import '../shared/format_util.dart';
import '../styles/layout_css.dart';
import '../view_data/weight_input.dart';
import '../widgets/cat_avatar.dart';
import '../widgets/date_dialog.dart';
import '../widgets/load_error_view.dart';
import '../widgets/record_form/symptom_form_fields.dart';
import '../widgets/record_form/weight_form_fields.dart';
import './util/snack_bar_util.dart';

// 一次性讀取：畫面開著的期間，貓的資料不會因為這個畫面的操作而改變（畫面實作規範第 3 段）
final _catProvider = FutureProvider.autoDispose.family<Cat, int>((ref, catID) {
  return ref.watch(catApiProvider).view(catID);
});

const double _avatarDiameter = 72;
const EdgeInsets _contentPadding = EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.xxl);

class RecordFormScreen extends ConsumerStatefulWidget {
  const RecordFormScreen({super.key, required this.catID, required this.recordType});

  final int catID;
  final RecordType recordType;

  @override
  ConsumerState<RecordFormScreen> createState() => _RecordFormScreenState();
}

class _RecordFormScreenState extends ConsumerState<RecordFormScreen> {
  // 預設今天，以手機的時區為準
  DateTime _eventDate = _today();
  // 只負責顯示；日期的實際值存在 _eventDate
  late final TextEditingController _dateController = TextEditingController(text: formatDate(_eventDate));

  // 症狀紀錄
  SymptomType? _symptomType;
  final TextEditingController _noteController = TextEditingController();

  // 體重紀錄
  final TextEditingController _weightController = TextEditingController();
  final FocusNode _weightFocusNode = FocusNode();

  bool _isSaving = false;

  @override
  void dispose() {
    _dateController.dispose();
    _noteController.dispose();
    _weightController.dispose();
    _weightFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<Cat> catAsync = ref.watch(_catProvider(widget.catID));
    final Cat? cat = catAsync.hasError ? null : catAsync.value;

    final Widget body;
    if (catAsync.hasError) {
      body = LoadErrorView(onRetry: () => ref.invalidate(_catProvider(widget.catID)));
    }
    else if (cat == null) {
      // 讀取中：留白（介面設計規範 3.4）
      body = const SizedBox.shrink();
    }
    else {
      body = _buildContent(cat);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_title(widget.recordType)),
        actions: [
          // 讀取中與讀取失敗時隱藏；儲存中暫時不能按，避免重複送出
          if (cat != null)
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: '儲存',
              color: Theme.of(context).colorScheme.primary,
              onPressed: _isSaving ? null : _onSave
            )
        ]
      ),
      body: body
    );
  }

  Widget _buildContent(Cat cat) {
    return ListView(
      padding: _contentPadding,
      children: [
        _buildCatRow(cat),
        const SizedBox(height: Spacing.lg),
        TextField(
          controller: _dateController,
          // 不用鍵盤輸入，點欄位只會開啟日期對話框（元件規格「日期欄位」）
          readOnly: true,
          canRequestFocus: false,
          onTap: _pickDate,
          decoration: const InputDecoration(
            labelText: '日期 *',
            floatingLabelBehavior: FloatingLabelBehavior.always
          )
        ),
        const SizedBox(height: Spacing.md),
        _buildFields()
      ]
    );
  }

  // 沒有標籤與外框；不能在表單裡更換貓
  Widget _buildCatRow(Cat cat) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        const CatAvatar(diameter: _avatarDiameter),
        const SizedBox(width: Spacing.md),
        // 貓名太長時換行
        Expanded(
          child: Text(cat.name, style: textTheme.titleMedium?.copyWith(color: colorScheme.onSurface))
        )
      ]
    );
  }

  Widget _buildFields() {
    return switch (widget.recordType) {
      RecordType.symptom => SymptomFormFields(
        symptomType: _symptomType,
        onSymptomTypeSelected: (symptomType) => setState(() => _symptomType = symptomType),
        noteController: _noteController
      ),
      RecordType.weight => WeightFormFields(
        weightController: _weightController,
        weightFocusNode: _weightFocusNode
      )
    };
  }

  // 必填，沒有「清除」；不能選未來的日期，最早用日期對話框預設的 1900/01/01
  Future<void> _pickDate() async {
    final DateDialogResult? result = await showDateDialog(
      context,
      initialDate: _eventDate,
      isRequired: true,
      lastDate: _today()
    );
    if (!mounted) return;

    if (result is DateDialogPicked) {
      setState(() {
        _eventDate = result.date;
        _dateController.text = formatDate(result.date);
      });
    }
  }

  Future<void> _onSave() async {
    final Future<void> Function()? create = switch (widget.recordType) {
      RecordType.symptom => _symptomCreate(),
      RecordType.weight => _weightCreate()
    };
    // 檢查沒有通過，已經提示
    if (create == null) return;

    setState(() => _isSaving = true);

    try {
      await create();
    }
    on ApiException {
      // 不分錯誤碼；保留輸入內容，留在表單
      if (!mounted) return;

      setState(() => _isSaving = false);
      showSnackBarMessage(context, '儲存失敗，請重試');
      return;
    }

    // 儲存中按了返回時，畫面已經移除，紀錄仍然存進去，不另外處理
    if (!mounted) return;

    // SnackBar 由 MaterialApp 層的 ScaffoldMessenger 顯示，離開表單後接著出現在貓咪個人頁
    FocusScope.of(context).unfocus();
    showSnackBarMessage(context, '已儲存');
    Navigator.of(context).pop();
  }

  // 檢查症狀紀錄的輸入；沒有通過時提示並回傳 null，通過時回傳呼叫 api 的函式
  Future<void> Function()? _symptomCreate() {
    final SymptomType? symptomType = _symptomType;
    if (symptomType == null) {
      showSnackBarMessage(context, '請選擇類型');
      return null;
    }

    final SymptomRecordApi api = ref.read(symptomRecordApiProvider);
    final DateTime eventDate = _eventDate;
    // 備註傳原始文字，去掉前後空白與空字串轉成 null 由 api 處理
    final String note = _noteController.text;

    return () => api.create(catID: widget.catID, eventDate: eventDate, symptomType: symptomType, note: note);
  }

  // 檢查體重紀錄的輸入；沒有通過時提示、游標移到重量欄位並回傳 null，通過時回傳呼叫 api 的函式
  Future<void> Function()? _weightCreate() {
    final int? weightInGrams = weightInGramsFromInput(_weightController.text);
    if (weightInGrams == null) {
      showSnackBarMessage(context, '請輸入大於 0、不超過 30 公斤的重量');
      _weightFocusNode.requestFocus();
      return null;
    }

    final WeightRecordApi api = ref.read(weightRecordApiProvider);
    final DateTime eventDate = _eventDate;

    return () => api.create(catID: widget.catID, eventDate: eventDate, weightInGrams: weightInGrams);
  }
}

DateTime _today() => DateUtils.dateOnly(clock.now());

String _title(RecordType recordType) {
  return switch (recordType) {
    RecordType.symptom => '症狀紀錄',
    RecordType.weight => '體重紀錄'
  };
}
