import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/repository.dart';
import '../../data/models/user.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/empty_state.dart';

enum RepoPeopleKind { stargazers, subscribers }

class RepoPeopleArgs {
  const RepoPeopleArgs(this.owner, this.name, this.kind);

  final String owner;
  final String name;
  final RepoPeopleKind kind;

  @override
  bool operator ==(Object other) =>
      other is RepoPeopleArgs &&
      other.owner == owner &&
      other.name == name &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(owner, name, kind);
}

final repoPeopleProvider =
    FutureProvider.family<List<GithubUser>, RepoPeopleArgs>(
        (Ref ref, RepoPeopleArgs args) {
  final api = ref.watch(apiProvider);
  return args.kind == RepoPeopleKind.stargazers
      ? api.stargazers(args.owner, args.name)
      : api.subscribers(args.owner, args.name);
});

final repoForksProvider = FutureProvider.family<List<Repository>, String>(
  (Ref ref, String full) {
    final List<String> parts = full.split('/');
    return ref.watch(apiProvider).forks(parts.first, parts.last);
  },
);

/// 仓库的 Stargazers / Watchers 列表
class RepoPeoplePage extends ConsumerWidget {
  const RepoPeoplePage({super.key, required this.args});

  final RepoPeopleArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<List<GithubUser>> users = ref.watch(repoPeopleProvider(args));
    final bool stars = args.kind == RepoPeopleKind.stargazers;
    return Scaffold(
      appBar: AppBar(title: Text(stars ? 'Stars' : 'Watching')),
      body: users.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: '加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(repoPeopleProvider(args)),
        ),
        data: (List<GithubUser> list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.people_outline_rounded,
              title: stars ? '还没有人 Star' : '还没有人 Watch',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppTokens.pagePadding),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (BuildContext context, int index) {
              final GithubUser user = list[index];
              return AppCard(
                padding: const EdgeInsets.all(12),
                onTap: () => context.push('/user/${user.login}'),
                child: Row(
                  children: <Widget>[
                    AppAvatar(
                        url: user.avatarUrl, login: user.login, size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        user.login,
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

/// 仓库 Fork 列表
class RepoForksPage extends ConsumerWidget {
  const RepoForksPage({super.key, required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<List<Repository>> forks =
        ref.watch(repoForksProvider('$owner/$name'));
    return Scaffold(
      appBar: AppBar(title: const Text('Forks')),
      body: forks.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: '加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(repoForksProvider('$owner/$name')),
        ),
        data: (List<Repository> list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.fork_right_rounded,
              title: '还没有 Fork',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppTokens.pagePadding),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (BuildContext context, int index) {
              final Repository repo = list[index];
              return AppCard(
                padding: const EdgeInsets.all(12),
                onTap: () =>
                    context.push('/repo/${repo.ownerLogin}/${repo.name}'),
                child: Row(
                  children: <Widget>[
                    AppIconBlock(icon: Icons.fork_right_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            repo.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: t.textPrimary,
                            ),
                          ),
                          if (repo.description?.isNotEmpty == true)
                            Text(
                              repo.description!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12, color: t.textSecondary),
                            ),
                        ],
                      ),
                    ),
                    AppChip(label: '★ ${formatCount(repo.stargazersCount)}'),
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
