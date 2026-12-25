/// 构建信息：版本号与构建戳都由构建参数注入，用来肉眼确认装的是哪一版。
class BuildInfo {
  const BuildInfo._();

  /// 发布前一律 0.0.x（x 为构建号），不进入 1.0.0。
  static const String version = '1.0.0';

  /// flutter build --dart-define=BUILD_STAMP=...
  static const String stamp =
      String.fromEnvironment('BUILD_STAMP', defaultValue: 'dev');

  static String get label =>
      stamp == 'dev' ? '版本 $version' : '版本 $version · $stamp';

  static String get labelEn =>
      stamp == 'dev' ? 'Version $version' : 'Version $version · $stamp';

  static String labelFor(bool zh) => zh ? label : labelEn;
}
