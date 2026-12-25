import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/trending_repo.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/empty_state.dart';

final trendingProvider = FutureProvider.family<List<TrendingRepo>, String>(
  (Ref ref, String since) => ref.watch(apiProvider).trending(since: since),
);

class TrendingPage extends ConsumerStatefulWidget {
  const TrendingPage({super.key});

  @override
  ConsumerState<TrendingPage> createState() => _TrendingPageState();
}

class _TrendingPageState extends ConsumerState<TrendingPage> {
  String _since = 'daily';

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<TrendingRepo>> data =
        ref.watch(trendingProvider(_since));
    return Scaffold(
      appBar: AppBar(title: const Text('Trending')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: <Widget>[
                for (final String key in <String>['daily', 'weekly', 'monthly'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: AppChip(
                      label: switch (key) {
                        'daily' => '今日',
                        'weekly' => '本周',
                        _ => '本月',
                      },
                      selected: _since == key,
                      onTap: () => setState(() => _since = key),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: data.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object error, StackTrace stack) => EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Trending 加载失败',
                message: '$error',
                actionLabel: '重试',
                onAction: () => ref.invalidate(trendingProvider(_since)),
              ),
              data: (List<TrendingRepo> repos) {
                if (repos.isEmpty) {
                  return const EmptyState(
                    icon: Icons.trending_up_rounded,
                    title: '今天没有趋势数据',
                    message: 'GitHub Trending 页面结构可能变了，或者网络不可用。',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async =>
                      ref.invalidate(trendingProvider(_since)),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    itemCount: repos.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (BuildContext context, int index) {
                      final TrendingRepo repo = repos[index];
                      return AppCard(
                        onTap: () => context.push(
                            '/repo/${repo.owner}/${repo.name}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                AppIconBlock(
                                    icon: Icons.article_outlined,
                                    size: AppTokens.iconBlockSize),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    repo.fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: context.tokens.textPrimary,
                                    ),
                                  ),
                                ),
                                if (repo.starsToday != null)
                                  AppBadge(
                                    label: repo.starsToday!,
                                    icon: Icons.star_rounded,
                                  ),
                              ],
                            ),
                            if (repo.description != null) ...<Widget>[
                              const SizedBox(height: 10),
                              Text(
                                repo.description!,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  color: context.tokens.textSecondary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: <Widget>[
                                if (repo.language != null)
                                  AppChip(label: repo.language!),
                                if (repo.stars != null)
                                  AppChip(
                                    label: repo.stars!,
                                    leading: Icon(
                                      Icons.star_rounded,
                                      size: 12,
                                      color: context.tokens.textSecondary,
                                    ),
                                  ),
                                if (repo.forks != null)
                                  AppChip(
                                    label: repo.forks!,
                                    leading: Icon(
                                      Icons.fork_right_rounded,
                                      size: 12,
                                      color: context.tokens.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
