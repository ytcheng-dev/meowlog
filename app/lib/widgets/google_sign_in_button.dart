import 'package:flutter/material.dart';

// 圖片是 Google 官方的按鈕圖，解析度版本由 Flutter 依裝置自動挑選
const String _lightImage = 'assets/images/google/sign_in_light.png';
const String _darkImage = 'assets/images/google/sign_in_dark.png';

class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, required this.onPressed});

  static const double width = 216;
  static const double height = 48;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    // 圖片用 Ink.image 畫在 Material 上，水波紋才會疊在圖片上面；Ink 不產生語意節點，標籤只朗讀一次
    return Semantics(
      label: 'Sign in with Google',
      button: true,
      child: Material(
        type: MaterialType.transparency,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: Ink.image(
          image: AssetImage(isDark ? _darkImage : _lightImage),
          width: width,
          height: height,
          fit: BoxFit.contain,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPressed
          )
        )
      )
    );
  }
}
