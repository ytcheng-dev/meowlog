abstract final class WeightLimit {
  // 改值時一起修改 docs/design/api/weight_record.md 與 record_form 畫面文件（docs/design/screens/record_form/README.md）
  static const int maxWeightInGrams = 30000;   // 體重的上限（30 公斤），只用來擋住輸入錯誤，例如漏打小數點
}
