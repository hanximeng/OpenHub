import 'package:flutter/material.dart';

/// KonaTa simpleWhite 设计令牌在本项目里的落地。
///
/// 规则（来自设计规范）：
/// - 浅灰蓝画布 + 纯白卡片 + 0.8dp 细边 + 零阴影；
/// - 强调色只用于主 CTA / 选中态 / 进度 / 链接；
/// - 圆角有层级：卡片 16 / 字段 12 / 按钮 14 / 图标块 10 / 胶囊 999。
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.background,
    required this.cardFill,
    required this.cardBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.fieldFill,
    required this.fieldBorder,
    required this.chipFill,
    required this.chipBorder,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.danger,
    required this.warning,
    required this.success,
    required this.navUnselected,
    required this.sheetFill,
    required this.scrim,
    required this.cardRadius,
    required this.fieldRadius,
    required this.buttonRadius,
    required this.iconBlockRadius,
    required this.chipRadius,
    required this.borderWidth,
  });

  final Color background;
  final Color cardFill;
  final Color cardBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color fieldFill;
  final Color fieldBorder;
  final Color chipFill;
  final Color chipBorder;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color danger;
  final Color warning;
  final Color success;
  final Color navUnselected;
  final Color sheetFill;
  final Color scrim;

  final double cardRadius;
  final double fieldRadius;
  final double buttonRadius;
  final double iconBlockRadius;
  final double chipRadius;
  final double borderWidth;

  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space5 = 20;
  static const double space6 = 24;
  static const double space8 = 32;

  static const double pagePadding = 16;
  static const double cardPadding = 16;
  static const double cardPaddingCompact = 14;
  static const double sectionGap = 24;
  static const double listRowMinHeight = 68;
  static const double iconBlockSize = 34;
  static const double buttonHeight = 44;
  static const double iconButtonSize = 40;
  static const double navHeight = 64;

  static AppTokens of(BuildContext context) =>
      Theme.of(context).extension<AppTokens>() ?? light(AppTokens.accentSeed);

  static const Color accentSeed = Color(0xFF2196F3);

  static AppTokens light(Color accent) {
    return AppTokens(
      background: const Color(0xFFF0F4F7),
      cardFill: Colors.white,
      cardBorder: const Color(0xFFE0E0E0),
      textPrimary: const Color(0xFF212121),
      textSecondary: const Color(0xFF757575),
      textTertiary: const Color(0xFF9E9E9E),
      fieldFill: const Color(0xFFF5F6F8),
      fieldBorder: const Color(0xFFE0E0E0),
      chipFill: Colors.white,
      chipBorder: const Color(0xFFE0E0E0),
      accent: accent,
      onAccent: Colors.white,
      accentSoft: accent.withValues(alpha: 0.14),
      danger: const Color(0xFFBA1A1A),
      warning: const Color(0xFFB5831F),
      success: const Color(0xFF2F7D5B),
      navUnselected: const Color(0xFF757575),
      sheetFill: Colors.white,
      scrim: const Color(0x33000000),
      cardRadius: 16,
      fieldRadius: 12,
      buttonRadius: 14,
      iconBlockRadius: 10,
      chipRadius: 999,
      borderWidth: 0.8,
    );
  }

  static AppTokens dark(Color accent) {
    return AppTokens(
      background: const Color(0xFF0E1014),
      cardFill: const Color(0xFF171A20),
      cardBorder: const Color(0x24FFFFFF),
      textPrimary: Colors.white,
      textSecondary: const Color(0xFFBDBDBD),
      textTertiary: const Color(0xFF8E949E),
      fieldFill: const Color(0xFF20242C),
      fieldBorder: const Color(0x1FFFFFFF),
      chipFill: const Color(0xFF171A20),
      chipBorder: const Color(0x24FFFFFF),
      accent: accent,
      onAccent: Colors.white,
      accentSoft: accent.withValues(alpha: 0.18),
      danger: const Color(0xFFFF8A80),
      warning: const Color(0xFFE0B356),
      success: const Color(0xFF6BC79B),
      navUnselected: const Color(0xFFBDBDBD),
      sheetFill: const Color(0xFF171A20),
      scrim: const Color(0x99000000),
      cardRadius: 16,
      fieldRadius: 12,
      buttonRadius: 14,
      iconBlockRadius: 10,
      chipRadius: 999,
      borderWidth: 0.8,
    );
  }

  @override
  AppTokens copyWith({
    Color? background,
    Color? cardFill,
    Color? cardBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? fieldFill,
    Color? fieldBorder,
    Color? chipFill,
    Color? chipBorder,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? danger,
    Color? warning,
    Color? success,
    Color? navUnselected,
    Color? sheetFill,
    Color? scrim,
    double? cardRadius,
    double? fieldRadius,
    double? buttonRadius,
    double? iconBlockRadius,
    double? chipRadius,
    double? borderWidth,
  }) {
    return AppTokens(
      background: background ?? this.background,
      cardFill: cardFill ?? this.cardFill,
      cardBorder: cardBorder ?? this.cardBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      fieldFill: fieldFill ?? this.fieldFill,
      fieldBorder: fieldBorder ?? this.fieldBorder,
      chipFill: chipFill ?? this.chipFill,
      chipBorder: chipBorder ?? this.chipBorder,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      danger: danger ?? this.danger,
      warning: warning ?? this.warning,
      success: success ?? this.success,
      navUnselected: navUnselected ?? this.navUnselected,
      sheetFill: sheetFill ?? this.sheetFill,
      scrim: scrim ?? this.scrim,
      cardRadius: cardRadius ?? this.cardRadius,
      fieldRadius: fieldRadius ?? this.fieldRadius,
      buttonRadius: buttonRadius ?? this.buttonRadius,
      iconBlockRadius: iconBlockRadius ?? this.iconBlockRadius,
      chipRadius: chipRadius ?? this.chipRadius,
      borderWidth: borderWidth ?? this.borderWidth,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      background: Color.lerp(background, other.background, t)!,
      cardFill: Color.lerp(cardFill, other.cardFill, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      fieldFill: Color.lerp(fieldFill, other.fieldFill, t)!,
      fieldBorder: Color.lerp(fieldBorder, other.fieldBorder, t)!,
      chipFill: Color.lerp(chipFill, other.chipFill, t)!,
      chipBorder: Color.lerp(chipBorder, other.chipBorder, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      success: Color.lerp(success, other.success, t)!,
      navUnselected: Color.lerp(navUnselected, other.navUnselected, t)!,
      sheetFill: Color.lerp(sheetFill, other.sheetFill, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      cardRadius: cardRadius,
      fieldRadius: fieldRadius,
      buttonRadius: buttonRadius,
      iconBlockRadius: iconBlockRadius,
      chipRadius: chipRadius,
      borderWidth: borderWidth,
    );
  }
}

extension AppTokensX on BuildContext {
  AppTokens get tokens => AppTokens.of(this);
}

/// 语义色板（用于设置里的强调色选择，与 KonaTa 预设保持一致）。
class AccentPreset {
  const AccentPreset(this.zh, this.en, this.color);

  final String zh;
  final String en;
  final Color color;
}

class AccentPresets {
  const AccentPresets._();

  static const List<AccentPreset> list = <AccentPreset>[
    AccentPreset('天空蓝', 'Sky blue', Color(0xFF2196F3)),
    AccentPreset('星夜紫', 'Starry purple', Color(0xFF7C5CFF)),
    AccentPreset('霓虹粉', 'Neon pink', Color(0xFFFF6392)),
    AccentPreset('琥珀金', 'Amber gold', Color(0xFFFFB300)),
    AccentPreset('翡翠绿', 'Jade green', Color(0xFF2BB673)),
    AccentPreset('雾灰蓝', 'Misty blue', Color(0xFF8E9AAF)),
  ];

  static String labelFor(Color color, bool zh) {
    for (final AccentPreset preset in list) {
      if (preset.color.toARGB32() == color.toARGB32()) {
        return zh ? preset.zh : preset.en;
      }
    }
    return '';
  }
}
