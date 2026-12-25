import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';

final branchesProvider = FutureProvider.family<List<String>, String>(
  (Ref ref, String full) {
    final List<String> parts = full.split('/');
    return ref.watch(apiProvider).branches(parts.first, parts.last);
  },
);

/// 分支列表：点一条分支 → 看该分支的提交。
class BranchesPage extends ConsumerWidget {
  const BranchesPage({super.key, required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<List<String>> branches =
        ref.watch(branchesProvider('$owner/$name'));
    return Scaffold(
      appBar: AppBar(title: const Text('分支')),
      body: branches.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.account_tree_outlined,
          title: '分支加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(branchesProvider('$owner/$name')),
        ),
        data: (List<String> list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.account_tree_outlined,
              title: '没有分支',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppTokens.pagePadding),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (BuildContext context, int index) {
              final String branch = list[index];
              return AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                onTap: () => context.push(
                  '/repo/$owner/$name/commits'
                  '?branch=${Uri.encodeComponent(branch)}',
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.account_tree_outlined,
                        size: 20, color: t.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        branch,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: t.textPrimary,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        size: 18, color: t.textTertiary),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
