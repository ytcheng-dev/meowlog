import 'package:flutter/material.dart';

// 先收掉目前的那一則，再顯示新的提示（畫面實作規範第 4 段）
void showSnackBarMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
