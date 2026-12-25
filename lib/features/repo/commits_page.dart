import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/commit.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import 'package:go_router/go_router.dart';

class CommitsArgs {
  const CommitsArgs(this.owner, this.name, this.branch);

  final String owner;
  final String name;
  final String? branch;

  @override
  bool operator ==(Object other) =>
      other is CommitsArgs &&
      other.owner == owner &&
      other.name == name &&
      other.branch == branch;

  @override
  int get hashCode => Object.hash(owner, name, branch);
}

final commitsListProvider =
    FutureProvider.family<List<Commit>, CommitsArgs>((Ref ref, CommitsArgs args) {
  return ref
      .watch(apiProvider)
      .commits(args.owner, args.name, branch: args.branch);
});

/// 全部提交：可按分支进入（branch 参数）。
class CommitsPage extends ConsumerWidget {
  const CommitsPage({super.key, required this.args});

  final CommitsArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<List<Commit>> commits =
        ref.watch(commitsListProvider(args));
    return Scaffold(
      appBar: AppBar(
        title: Text(args.branch == null ? '提交记录' : '提交 · ${args.branch}'),
      ),
      body: commits.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.commit_rounded,
          title: '提交加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(commitsListProvider(args)),
        ),
        data: (List<Commit> list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.commit_rounded,
              title: '没有提交',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppTokens.pagePadding),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (BuildContext context, int index) {
              final Commit commit = list[index];
              return AppCard(
                onTap: () => context.push(
                    '/repo/${args.owner}/${args.name}/commit/${commit.sha}'),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppIconBlock(icon: Icons.commit_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            commit.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                              color: t.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${commit.shortSha} · ${commit.authorLogin ?? commit.authorName ?? ''}'
                            ' · ${formatTimeAgo(commit.date)}',
                            style:
                                TextStyle(fontSize: 11, color: t.textTertiary),
                          ),
                        ],
                      ),
                    ),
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
