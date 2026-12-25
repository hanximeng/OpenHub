import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// 白卡：零阴影 + 0.8dp 细边 + 16 圆角。所有页面统一用它，不自己写 Container 描边。
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.cardPadding),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.onLongPress,
    this.compact = false,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool compact;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final BorderRadius radius = BorderRadius.circular(t.cardRadius);
    return Padding(
      padding: margin,
      child: Material(
        color: t.cardFill,
        clipBehavior: clipBehavior,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: t.cardBorder, width: t.borderWidth),
        ),
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: compact
                ? const EdgeInsets.all(AppTokens.cardPaddingCompact)
                : padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 一组行卡片：内部用 0.8dp 分割线，左侧缩进对齐图标块右侧。
class AppCardGroup extends StatelessWidget {
  const AppCardGroup({
    super.key,
    required this.children,
    this.dividerIndent = 16 + AppTokens.iconBlockSize + 12,
    this.margin = EdgeInsets.zero,
  });

  final List<Widget> children;
  final double dividerIndent;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Padding(
      padding: margin,
      child: Material(
        color: t.cardFill,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.cardRadius),
          side: BorderSide(color: t.cardBorder, width: t.borderWidth),
        ),
        child: Column(
          children: <Widget>[
            for (int i = 0; i < children.length; i++) ...<Widget>[
              if (i > 0)
                Divider(
                  height: t.borderWidth,
                  thickness: t.borderWidth,
                  indent: dividerIndent,
                  color: t.cardBorder,
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// 列表行：图标块 34 + 标题 14/500 + 副标题 12，行高 ≥ 68。
class AppCardItem extends StatelessWidget {
  const AppCardItem({
    super.key,
    this.leading,
    this.leadingIcon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  });

  final Widget? leading;
  final IconData? leadingIcon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final Widget? lead = leading ??
        (leadingIcon == null
            ? null
            : AppIconBlock(icon: leadingIcon!, size: AppTokens.iconBlockSize));
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(minHeight: AppTokens.listRowMinHeight),
        child: Padding(
          padding: padding,
          child: Row(
            children: <Widget>[
              if (lead != null) ...<Widget>[lead, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: t.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          color: t.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 12),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 34×34 中性图标块（中性 6% 底 + 10 圆角）。
class AppIconBlock extends StatelessWidget {
  const AppIconBlock({
    super.key,
    required this.icon,
    this.size = AppTokens.iconBlockSize,
    this.color,
  });

  final IconData icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: t.textPrimary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(t.iconBlockRadius),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: size * 0.53,
        color: color ?? t.textSecondary,
      ),
    );
  }
}
