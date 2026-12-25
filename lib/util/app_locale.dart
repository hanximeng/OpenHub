/// 当前界面语言（由 MaterialApp.builder 每帧写入），供无 BuildContext 的工具函数使用。
class AppLocale {
  const AppLocale._();

  static bool zh = true;

  static void setLanguageCode(String? code) {
    zh = code != 'en';
  }
}
