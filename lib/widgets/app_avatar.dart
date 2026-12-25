import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import '../theme/app_tokens.dart';

/// 头像：支持「禁用网络图片」时直接显示首字母占位。
class AppAvatar extends ConsumerWidget {
  const AppAvatar({
    super.key,
    required this.url,
    required this.login,
    this.size = 40,
  });

  final String? url;
  final String login;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool disabled = ref.watch(settingsProvider).disableImages;
    final String src = url ?? '';
    if (disabled || src.isEmpty) {
      return _fallback(context);
    }
    return ClipOval(
      child: Image.network(
        src,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(context),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    final AppTokens t = context.tokens;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: t.textPrimary.withValues(alpha: 0.06),
        shape: BoxShape.circle,
      ),
      child: Text(
        login.isEmpty ? '?' : login.substring(0, 1).toUpperCase(),
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w600,
          color: t.textSecondary,
        ),
      ),
    );
  }
}
