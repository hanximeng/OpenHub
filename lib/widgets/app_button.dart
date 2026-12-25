import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

enum AppButtonKind { primary, secondary, ghost, danger }

/// 按钮：主按钮 44/14 圆角 + accent 低透明 glow；次按钮白底细边；ghost 只有文字。
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.kind = AppButtonKind.primary,
    this.expand = false,
    this.dense = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonKind kind;
  final bool expand;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final bool disabled = onPressed == null;
    final double height = dense ? 40 : AppTokens.buttonHeight;
    final BorderRadius radius = BorderRadius.circular(t.buttonRadius);

    Color bg;
    Color fg;
    BorderSide side = BorderSide.none;
    List<BoxShadow> shadow = const <BoxShadow>[];

    switch (kind) {
      case AppButtonKind.primary:
        bg = t.accent;
        fg = t.onAccent;
        shadow = <BoxShadow>[
          BoxShadow(
            color: t.accent.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
            spreadRadius: -4,
          ),
        ];
      case AppButtonKind.secondary:
        bg = t.cardFill;
        fg = t.textPrimary;
        side = BorderSide(color: t.cardBorder, width: 1);
      case AppButtonKind.ghost:
        bg = Colors.transparent;
        fg = t.textSecondary;
      case AppButtonKind.danger:
        bg = t.danger.withValues(alpha: 0.10);
        fg = t.danger;
        side = BorderSide(color: t.danger.withValues(alpha: 0.26), width: 1);
    }

    if (disabled) {
      bg = bg.withValues(alpha: 0.4);
      fg = fg.withValues(alpha: 0.6);
    }

    final Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: side == BorderSide.none ? null : Border.fromBorderSide(side),
        boxShadow: shadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            child: expand
                ? content
                : Row(mainAxisSize: MainAxisSize.min, children: <Widget>[content]),
          ),
        ),
      ),
    );
  }
}

/// 圆形图标按钮：40 直径、白底、0.8 细边。
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final Widget button = Material(
      color: t.cardFill,
      shape: CircleBorder(
        side: BorderSide(color: t.cardBorder, width: t.borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: AppTokens.iconButtonSize,
          height: AppTokens.iconButtonSize,
          child: Icon(icon, size: 19, color: t.textSecondary),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
