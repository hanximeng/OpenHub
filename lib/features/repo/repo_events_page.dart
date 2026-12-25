import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/event.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/empty_state.dart';
import '../news/news_page.dart';

final repoEventsProvider = FutureProvider.family<List<GithubEvent>, String>(
  (Ref ref, String full) {
    final List<String> parts = full.split('/');
    return ref.watch(apiProvider).repoEvents(parts.first, parts.last);
  },
);

class RepoEventsPage extends ConsumerWidget {
  const RepoEventsPage({super.key, required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<GithubEvent>> events =
        ref.watch(repoEventsProvider('$owner/$name'));
    return Scaffold(
      appBar: AppBar(title: const Text('活动')),
      body: events.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: '加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(repoEventsProvider('$owner/$name')),
        ),
        data: (List<GithubEvent> list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.history_rounded,
              title: '暂无公开活动',
            );
          }
          return RefreshIndicator(
            onRefresh: () async =>
                ref.invalidate(repoEventsProvider('$owner/$name')),
            child: ListView.builder(
              padding: const EdgeInsets.all(AppTokens.pagePadding),
              itemCount: list.length,
              itemBuilder: (BuildContext context, int index) =>
                  EventCard(event: list[index]),
            ),
          );
        },
      ),
    );
  }
}
