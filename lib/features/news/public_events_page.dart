import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/event.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/empty_state.dart';
import 'news_page.dart';

final publicEventsProvider = FutureProvider<List<GithubEvent>>((Ref ref) {
  return ref.watch(apiProvider).publicEvents();
});

/// 公共动态：GitHub 全站公开事件。
class PublicEventsPage extends ConsumerWidget {
  const PublicEventsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<GithubEvent>> events =
        ref.watch(publicEventsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('公共动态')),
      body: events.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.public_off_rounded,
          title: '加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(publicEventsProvider),
        ),
        data: (List<GithubEvent> items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.public_rounded,
              title: '暂时没有公开动态',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(publicEventsProvider),
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(
                  AppTokens.pagePadding, 8, AppTokens.pagePadding, 32),
              itemCount: items.length,
              itemBuilder: (BuildContext context, int index) =>
                  EventCard(event: items[index]),
            ),
          );
        },
      ),
    );
  }
}
