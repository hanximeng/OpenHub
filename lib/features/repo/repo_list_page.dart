import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/repository.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/empty_state.dart';

class RepoListArgs {
  const RepoListArgs(this.login, {this.starred = false});

  final String login;
  final bool starred;

  @override
  bool operator ==(Object other) =>
      other is RepoListArgs &&
      other.login == login &&
      other.starred == starred;

  @override
  int get hashCode => Object.hash(login, starred);
}

final repoListProvider =
    FutureProvider.family<List<Repository>, RepoListArgs>((Ref ref, RepoListArgs args) {
  final api = ref.watch(apiProvider);
  return args.starred ? api.starredRepos(args.login) : api.userRepos(args.login);
});

/// 仓库列表：我的仓库 / 星标仓库共用。
class RepoListPage extends ConsumerWidget {
  const RepoListPage({super.key, required this.args});

  final RepoListArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<List<Repository>> repos = ref.watch(repoListProvider(args));
    return Scaffold(
      appBar: AppBar(
        title: Text(args.starred ? '星标版本库' : '我的版本库'),
      ),
      body: repos.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: '加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(repoListProvider(args)),
        ),
        data: (List<Repository> items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.folder_open_rounded,
              title: args.starred ? '还没有星标版本库' : '还没有版本库',
              message: args.starred ? '在仓库页点星标后，会出现在这里。' : null,
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(repoListProvider(args)),
            child: ListView.separated(
              padding: const EdgeInsets.all(AppTokens.pagePadding),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (BuildContext context, int index) {
                final Repository repo = items[index];
                return AppCard(
                  onTap: () =>
                      context.push('/repo/${repo.ownerLogin}/${repo.name}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          AppIconBlock(
                            icon: repo.fork
                                ? Icons.fork_right_rounded
                                : Icons.folder_outlined,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              repo.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: t.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (repo.description?.isNotEmpty == true) ...<Widget>[
                        const SizedBox(height: 10),
                        Text(
                          repo.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: t.textSecondary,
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
                          AppChip(label: '★ ${formatCount(repo.stargazersCount)}'),
                          AppChip(label: '⑂ ${formatCount(repo.forksCount)}'),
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
    );
  }
}
