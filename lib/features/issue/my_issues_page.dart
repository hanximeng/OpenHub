import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/issue.dart';
import '../../state/app_state.dart';
import '../../state/current_user.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_label.dart';

class IssuesOverview {
  const IssuesOverview({this.mine = const <Issue>[], this.incoming = const <Issue>[]});

  /// 我提出的（含已关闭）
  final List<Issue> mine;

  /// 我名下版本库中由他人提出、仍未关闭的
  final List<Issue> incoming;
}

final issuesOverviewProvider =
    FutureProvider.family<IssuesOverview, String>((Ref ref, String filter) async {
  final user = await ref.watch(currentUserProvider.future);
  if (user == null) return const IssuesOverview();
  final api = ref.watch(apiProvider);
  final List<List<Issue>> lists = await Future.wait<List<Issue>>(
    <Future<List<Issue>>>[
      api.myIssuesByFilter(filter, state: 'all'),
      api.openIssuesInMyRepos(user.login),
    ],
  );
  final Set<int> mineIds = lists[0].map((Issue e) => e.id).toSet();
  final List<Issue> incoming = lists[1]
      .where((Issue e) => !mineIds.contains(e.id))
      .toList(growable: false);
  return IssuesOverview(mine: lists[0], incoming: incoming);
});

/// 问题：我提出的（含已关闭）+ 我的版本库里他人提出且未关闭的
class MyIssuesPage extends ConsumerStatefulWidget {
  const MyIssuesPage({super.key});

  @override
  ConsumerState<MyIssuesPage> createState() => _MyIssuesPageState();
}

class _MyIssuesPageState extends ConsumerState<MyIssuesPage> {
  String _filter = 'created';

  static const Map<String, String> _filters = <String, String>{
    'created': '我提出的',
    'assigned': '分配给我',
    'mentioned': '提到我',
  };

  @override
  Widget build(BuildContext context) {
    final AsyncValue<IssuesOverview> data =
        ref.watch(issuesOverviewProvider(_filter));
    return Scaffold(
      appBar: AppBar(title: const Text('问题')),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: '加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(issuesOverviewProvider(_filter)),
        ),
        data: (IssuesOverview overview) {
          if (overview.mine.isEmpty && overview.incoming.isEmpty) {
            return const EmptyState(
              icon: Icons.error_outline_rounded,
              title: '还没有问题',
              message: '你提出的问题，以及他人给你版本库提的问题，都会出现在这里。',
            );
          }
          return RefreshIndicator(
            onRefresh: () async =>
                ref.invalidate(issuesOverviewProvider(_filter)),
            child: ListView(
              padding: const EdgeInsets.all(AppTokens.pagePadding),
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  children: <Widget>[
                    for (final MapEntry<String, String> entry
                        in _filters.entries)
                      AppChip(
                        label: entry.value,
                        selected: _filter == entry.key,
                        onTap: () => setState(() => _filter = entry.key),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (overview.incoming.isNotEmpty) ...<Widget>[
                  SectionLabel('我的版本库 · 待处理', hint: '${overview.incoming.length}'),
                  for (final Issue issue in overview.incoming) ...<Widget>[
                    _IssueTile(issue: issue, tag: '他人提出'),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: AppTokens.sectionGap),
                ],
                if (overview.mine.isNotEmpty) ...<Widget>[
                  SectionLabel(_filters[_filter] ?? '', hint: '${overview.mine.length}'),
                  for (final Issue issue in overview.mine) ...<Widget>[
                    _IssueTile(issue: issue, tag: '我提出'),
                    const SizedBox(height: 10),
                  ],
                ],
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _IssueTile extends StatelessWidget {
  const _IssueTile({required this.issue, required this.tag});

  final Issue issue;
  final String tag;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final String repo = _repoFromHtml(issue.htmlUrl);
    final bool open = issue.state == 'open';
    return AppCard(
      onTap: repo.isEmpty
          ? null
          : () => context.push('/issue/$repo/${issue.number}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              AppBadge(
                label: open ? '开启' : '已关闭',
                color: open ? t.success : t.textSecondary,
                icon: open
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
              ),
              const SizedBox(width: 6),
              AppBadge(label: tag, color: t.accent),
              if (issue.isPullRequest) ...<Widget>[
                const SizedBox(width: 6),
                const AppBadge(label: 'PR', icon: Icons.merge_rounded),
              ],
              const Spacer(),
              Text(
                formatTimeAgo(issue.updatedAt ?? issue.createdAt),
                style: TextStyle(fontSize: 11, color: t.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            issue.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: t.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            repo.isEmpty ? '#${issue.number}' : '$repo · #${issue.number} · ${issue.comments} 条评论',
            style: TextStyle(fontSize: 12, color: t.textSecondary),
          ),
        ],
      ),
    );
  }

  static String _repoFromHtml(String? htmlUrl) {
    if (htmlUrl == null || htmlUrl.isEmpty) return '';
    final List<String> parts = Uri.parse(htmlUrl).pathSegments;
    if (parts.length >= 2) return '${parts[0]}/${parts[1]}';
    return '';
  }
}
