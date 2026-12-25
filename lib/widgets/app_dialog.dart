import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class AppDialogAction {
  const AppDialogAction({
    required this.label,
    this.onPressed,
    this.destructive = false,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool destructive;
  final bool primary;
}

/// 统一风格弹窗：圆角卡片、标题 + 内容 + 右下操作，替代裸 AlertDialog。
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  String? message,
  Widget? content,
  List<AppDialogAction> actions = const <AppDialogAction>[],
  bool dismissible = true,
}) {
  final AppTokens t = context.tokens;
  return showDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    builder: (BuildContext context) {
      return Dialog(
        backgroundColor: t.cardFill,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.cardRadius),
          side: BorderSide(color: t.cardBorder, width: t.borderWidth),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: t.textPrimary,
                ),
              ),
              if (message != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.6,
                    color: t.textSecondary,
                  ),
                ),
              ],
              if (content != null) ...<Widget>[
                const SizedBox(height: 14),
                Flexible(child: content),
              ],
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  for (final AppDialogAction action in actions) ...<Widget>[
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: action.onPressed ??
                          () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: action.destructive
                            ? t.danger
                            : action.primary
                                ? t.accent
                                : t.textSecondary,
                        textStyle: TextStyle(
                          fontSize: 14,
                          fontWeight: action.primary || action.destructive
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                      child: Text(action.label),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// 二次确认弹窗
Future<bool> showAppConfirm({
  required BuildContext context,
  required String title,
  String? message,
  String confirmLabel = '确定',
  String cancelLabel = '取消',
  bool destructive = false,
}) async {
  final bool? ok = await showAppDialog<bool>(
    context: context,
    title: title,
    message: message,
    actions: <AppDialogAction>[
      AppDialogAction(
        label: cancelLabel,
        onPressed: () => Navigator.of(context).pop(false),
      ),
      AppDialogAction(
        label: confirmLabel,
        destructive: destructive,
        primary: !destructive,
        onPressed: () => Navigator.of(context).pop(true),
      ),
    ],
  );
  return ok ?? false;
}
