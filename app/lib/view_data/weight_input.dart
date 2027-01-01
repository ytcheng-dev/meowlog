import '../constants/weight_limit.dart';

// 把紀錄表單重量欄位的文字換算成公克（docs/design/screens/record_form/README.md 第 5 段）。
// 公斤乘 1000 後四捨五入，不直接捨去小數，因為浮點數的誤差會讓 1.15 * 1000 變成 1149.999…
//
// 沒填、不是數字、不大於 0 或超過 WeightLimit.maxWeightInGrams 時回傳 null。
// 欄位已限制只能輸入數字與一個小數點，「.5」「5.」「05」也能由 double.tryParse 換算
int? weightInGramsFromInput(String text) {
  final double? weightInKilograms = double.tryParse(text);
  if (weightInKilograms == null) return null;

  // 整數部分不限位數，數字很大時 double 會變成 Infinity，round() 會拋出例外，所以先擋掉超過上限的值
  if (weightInKilograms * 1000 > WeightLimit.maxWeightInGrams + 1) return null;

  final int weightInGrams = (weightInKilograms * 1000).round();
  if (weightInGrams <= 0 || weightInGrams > WeightLimit.maxWeightInGrams) return null;

  return weightInGrams;
}
