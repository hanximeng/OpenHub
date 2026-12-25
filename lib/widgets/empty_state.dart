import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_button.dart';

/// 空态 / 错误态：中性图标 28、标题 16/600、说明 13/400，最多 2 行。
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 28, color: t.textSecondary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: t.textPrimary,
              ),
            ),
            if (message != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: t.textSecondary,
                ),
              ),
            ],
            if (actionLabel != null) ...<Widget>[
              const SizedBox(height: 16),
              AppButton(
                label: actionLabel!,
                onPressed: onAction,
                dense: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 首屏骨架：零阴影，用中性块占位，避免彩色插画。
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.items = 5});

  final int items;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return ListView.separated(
      padding: const EdgeInsets.all(AppTokens.pagePadding),
      itemCount: items,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (BuildContext context, int index) {
        return Container(
          decoration: BoxDecoration(
            color: t.cardFill,
            borderRadius: BorderRadius.circular(t.cardRadius),
            border: Border.all(color: t.cardBorder, width: t.borderWidth),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  _bar(t, 32, 32, radius: 16),
                  const SizedBox(width: 12),
                  _bar(t, 96, 12),
                ],
              ),
              const SizedBox(height: 14),
              _bar(t, double.infinity, 14),
              const SizedBox(height: 8),
              _bar(t, 180, 12),
            ],
          ),
        );
      },
    );
  }

  Widget _bar(AppTokens t, double w, double h, {double radius = 6}) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: t.textPrimary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
