import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/notification.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/empty_state.dart';

final notificationsProvider =
    FutureProvider<List<GithubNotification>>((Ref ref) {
  return ref.watch(apiProvider).notifications();
});

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<List<GithubNotification>> data =
        ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('通知')),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.notifications_off_outlined,
          title: '通知加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(notificationsProvider),
        ),
        data: (List<GithubNotification> items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: '没有未读通知',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(notificationsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(AppTokens.pagePadding),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (BuildContext context, int index) {
                final GithubNotification n = items[index];
                final String repo = n.repoName ?? '';
                final List<String> parts = repo.split('/');
                return AppCard(
                  onTap: parts.length == 2
                      ? () => context.push('/repo/${parts.first}/${parts.last}')
                      : null,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AppIconBlock(
                        icon: switch (n.type) {
                          'Issue' => Icons.error_outline_rounded,
                          'PullRequest' => Icons.merge_rounded,
                          'Release' => Icons.local_offer_outlined,
                          'Commit' => Icons.commit_rounded,
                          _ => Icons.notifications_none_rounded,
                        },
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              n.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: t.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: <Widget>[
                                if (n.reason != null)
                                  AppChip(label: n.reason!),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    repo,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: t.textTertiary,
                                    ),
                                  ),
                                ),
                                Text(
                                  formatTimeAgo(n.updatedAt),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: t.textTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
