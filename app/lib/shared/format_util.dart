// 兩個以上的層都會用到的顯示格式（開發規範第 3 段的 shared/）

// 日期的顯示格式 yyyy/MM/dd。日期欄位沒有時區，所以不轉換時區
String formatDate(DateTime date) {
  return '${date.year}/${_twoDigits(date.month)}/${_twoDigits(date.day)}';
}

// 時間的顯示格式 yyyy/MM/dd HH:mm，以手機的時區顯示（帳號與同步的畫面文件）
String formatDateTime(DateTime dateTime) {
  final DateTime local = dateTime.toLocal();

  return '${formatDate(local)} ${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
