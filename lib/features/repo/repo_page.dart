import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/commit.dart';
import '../../data/models/issue.dart';
import '../../data/models/release.dart';
import '../../data/models/repo_content.dart';
import '../../data/models/repository.dart';
import '../../state/app_state.dart';
import '../../state/local_store.dart';
import '../../state/current_user.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../util/app_locale.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_label.dart';
import '../../widgets/markdown_view.dart';
import '../../services/download_service.dart';
import '../../l10n/strings.dart';
import 'releases_page.dart';

final repoProvider =
    FutureProvider.family<Repository, String>((Ref ref, String full) {
  final List<String> parts = full.split('/');
  return ref.watch(apiProvider).repo(parts.first, parts.last);
});

final repoContentsProvider =
    FutureProvider.family<List<RepoContent>, String>((Ref ref, String full) {
  final List<String> parts = full.split('/');
  return ref.watch(apiProvider).contents(parts.first, parts.last);
});

/// 当前账号是否星标了该版本库
final repoStarredProvider =
    FutureProvider.family<bool, String>((Ref ref, String full) {
  final List<String> parts = full.split('/');
  return ref.watch(apiProvider).isStarred(parts.first, parts.last);
});

/// 关注状态：null 表示未关注
final repoWatchingProvider =
    FutureProvider.family<bool?, String>((Ref ref, String full) {
  final List<String> parts = full.split('/');
  return ref.watch(apiProvider).isWatching(parts.first, parts.last);
});

final repoCommitsProvider =
    FutureProvider.family<List<Commit>, String>((Ref ref, String full) {
  final List<String> parts = full.split('/');
  return ref.watch(apiProvider).commits(parts.first, parts.last, perPage: 20);
});

/// key = "owner/name|state"
final repoIssuesProvider =
    FutureProvider.family<List<Issue>, String>((Ref ref, String key) {
  final List<String> parts = key.split('|');
  final List<String> repo = parts.first.split('/');
  return ref
      .watch(apiProvider)
      .issues(repo.first, repo.last, state: parts.length > 1 ? parts[1] : 'open');
});

class RepoPage extends ConsumerWidget {
  const RepoPage({super.key, required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String full = '$owner/$name';
    final AsyncValue<Repository> repo = ref.watch(repoProvider(full));
    final bool bookmarked = ref
        .watch(bookmarkProvider)
        .any((StorageEntry e) => e.fullName == full);
    final bool starred = ref.watch(repoStarredProvider(full)).value ?? false;
    final bool? watching = ref.watch(repoWatchingProvider(full)).value;
    final AppTokens t = context.tokens;
    final S s = S.of(context);
    final bool isOwner =
        ref.watch(currentUserProvider).value?.login == owner;

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(name),
          actions: <Widget>[
            IconButton(
              tooltip: starred ? '取消星标' : '星标',
              icon: Icon(
                starred ? Icons.star_rounded : Icons.star_border_rounded,
                color: starred ? t.accent : null,
              ),
              onPressed: () async {
                try {
                  await ref.read(apiProvider).setStarred(owner, name, !starred);
                  ref.invalidate(repoStarredProvider(full));
                  ref.invalidate(repoProvider(full));
                } catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('星标失败：$error')),
                  );
                }
              },
            ),
            IconButton(
              tooltip: '新建 Issue',
              icon: const Icon(Icons.add_comment_outlined),
              onPressed: () => context.push('/new-issue/$owner/$name'),
            ),
            if (isOwner)
              IconButton(
                tooltip: '管理版本库',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => context.push('/repo/$owner/$name/manage'),
              ),
            PopupMenuButton<String>(
              tooltip: '更多',
              onSelected: (String value) async {
                final api = ref.read(apiProvider);
                try {
                  switch (value) {
                    case 'watch':
                      await api.setWatching(owner, name, watching != true);
                      ref.invalidate(repoWatchingProvider(full));
                      ref.invalidate(repoProvider(full));
                    case 'fork':
                      final Repository created = await api.forkRepo(owner, name);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('已创建版本库分支 ${created.fullName}'),
                          action: SnackBarAction(
                            label: '打开',
                            onPressed: () => context.push(
                                '/repo/${created.ownerLogin}/${created.name}'),
                          ),
                        ),
                      );
                    case 'bookmark':
                      await ref.read(bookmarkProvider.notifier).toggle(
                            StorageEntry(
                              fullName: full,
                              kind: 'repo',
                              time: DateTime.now(),
                              description: repo.value?.description,
                            ),
                          );
                    case 'events':
                      if (!context.mounted) return;
                      context.push('/repo/$owner/$name/events');
                    case 'wiki':
                      if (!context.mounted) return;
                      context.push('/repo/$owner/$name/wiki');
                    case 'zip':
                      final String branch = repo.value?.defaultBranch ?? 'main';
                      final AppSettings settings = ref.read(settingsProvider);
                      final String message =
                          await DownloadService.enqueue(
                        url:
                            'https://github.com/$owner/$name/archive/refs/heads/$branch.zip',
                        fileName: '$name-$branch.zip',
                        mirrorBase:
                            settings.useMirror ? settings.mirrorBase : null,
                        useSystemDownloader: settings.useSystemDownloader,
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(message)),
                      );
                  }
                } catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('操作失败：$error')),
                  );
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'watch',
                  child: Text(watching == true ? '取消关注' : '关注版本库'),
                ),
                const PopupMenuItem<String>(
                  value: 'fork',
                  child: Text('创建版本库分支'),
                ),
                PopupMenuItem<String>(
                  value: 'bookmark',
                  child: Text(bookmarked ? '移出书签' : '加入书签'),
                ),
                const PopupMenuItem<String>(
                  value: 'events',
                  child: Text('版本库活动'),
                ),
                const PopupMenuItem<String>(
                  value: 'zip',
                  child: Text('下载源码 ZIP'),
                ),
                const PopupMenuItem<String>(
                  value: 'wiki',
                  child: Text('Wiki'),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: <Widget>[
              Tab(text: s.overview),
              Tab(text: s.files),
              Tab(text: s.commits),
              Tab(text: s.issues),
              Tab(text: s.releases),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _OverviewTab(owner: owner, name: name),
            _FilesTab(owner: owner, name: name),
            _CommitsTab(owner: owner, name: name),
            _IssuesTab(owner: owner, name: name),
            _ReleasesTab(owner: owner, name: name),
          ],
        ),
      ),
    );
  }
}

/// 概览：简介 + 关键信息 + 最近提交 / Issue / Release 预览（全部可点）

final readmeProvider =
    FutureProvider.family<String, String>((Ref ref, String full) {
  final List<String> parts = full.split('/');
  return ref.watch(apiProvider).readme(parts.first, parts.last);
});

/// 概览：仓库头卡 + README（Markdown 渲染）+ 关键信息
class _OverviewTab extends ConsumerWidget {
  const _OverviewTab({required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String full = '$owner/$name';
    final AppTokens t = context.tokens;
    final AsyncValue<Repository> repo = ref.watch(repoProvider(full));
    final AsyncValue<String> readme = ref.watch(readmeProvider(full));

    return repo.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stack) => EmptyState(
        icon: Icons.cloud_off_rounded,
        title: '仓库加载失败',
        message: '$error',
        actionLabel: '重试',
        onAction: () => ref.invalidate(repoProvider(full)),
      ),
      data: (Repository data) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final bool recorded = ref
              .read(traceProvider)
              .any((StorageEntry e) => e.fullName == full);
          if (!recorded) {
            ref.read(traceProvider.notifier).record(
                  StorageEntry(
                    fullName: full,
                    kind: 'repo',
                    time: DateTime.now(),
                    description: data.description,
                  ),
                );
          }
        });

        return ListView(
          padding: const EdgeInsets.all(AppTokens.pagePadding),
          children: <Widget>[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      AppIconBlock(icon: Icons.folder_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          data.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: t.textPrimary,
                          ),
                        ),
                      ),
                      if (data.fork) AppBadge(label: 'fork', color: t.textSecondary),
                    ],
                  ),
                  if (data.description?.isNotEmpty == true) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      data.description!,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.55,
                        color: t.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // 指标条：四等分 + 细分隔线，替代原来一排大小不一的胶囊
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: t.fieldFill,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: <Widget>[
                        _RepoStat(
                          icon: Icons.star_rounded,
                          value: formatCount(data.stargazersCount),
                          label: AppLocale.zh ? '星标' : 'Stars',
                          onTap: () => context
                              .push('/repo/$owner/$name/stargazers'),
                        ),
                        _StatDivider(color: t.cardBorder),
                        _RepoStat(
                          icon: Icons.fork_right_rounded,
                          value: formatCount(data.forksCount),
                          label: AppLocale.zh ? '版本库分支' : 'Forks',
                          onTap: () => context.push('/repo/$owner/$name/forks'),
                        ),
                        _StatDivider(color: t.cardBorder),
                        _RepoStat(
                          icon: Icons.error_outline_rounded,
                          value: formatCount(data.openIssuesCount),
                          label: AppLocale.zh ? '问题' : 'Issues',
                          onTap: () =>
                              DefaultTabController.of(context).animateTo(3),
                        ),
                        _StatDivider(color: t.cardBorder),
                        _RepoStat(
                          icon: Icons.people_outline_rounded,
                          value: formatCount(data.subscribersCount),
                          label: AppLocale.zh ? '关注者' : 'Watching',
                          onTap: () => context
                              .push('/repo/$owner/$name/subscribers'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      if (data.language != null)
                        AppChip(
                          label: data.language!,
                          leading: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: t.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      const Spacer(),
                      if (data.defaultBranch.isNotEmpty)
                        AppChip(
                          label: data.defaultBranch,
                          leading: Icon(Icons.account_tree_outlined,
                              size: 12, color: t.textSecondary),
                          onTap: () =>
                              context.push('/repo/$owner/$name/branches'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.sectionGap),
            const SectionLabel('README', hint: '来自仓库根目录'),
            readme.when(
              loading: () => const AppCard(
                child: SizedBox(
                  height: 80,
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
              ),
              error: (Object error, StackTrace stack) => AppCard(
                child: Text(
                  'README 加载失败：$error',
                  style: TextStyle(fontSize: 13, color: t.textSecondary),
                ),
              ),
              data: (String markdown) {
                if (markdown.trim().isEmpty) {
                  return AppCard(
                    child: Text(
                      '这个仓库没有 README。',
                      style: TextStyle(fontSize: 13, color: t.textSecondary),
                    ),
                  );
                }
                return AppCard(
                  child: MarkdownView(
                    data: markdown,
                    repoFullName: full,
                    branch: data.defaultBranch.isEmpty ? 'HEAD' : data.defaultBranch,
                  ),
                );
              },
            ),
            const SizedBox(height: AppTokens.sectionGap),
            const SectionLabel('信息'),
            AppCardGroup(
              children: <Widget>[
                if (data.fork &&
                    (data.parentFullName?.contains('/') ?? false))
                  AppCardItem(
                    leadingIcon: Icons.fork_right_rounded,
                    title: '上游仓库',
                    subtitle: data.parentFullName!,
                    trailing: Icon(Icons.chevron_right_rounded,
                        color: t.textTertiary),
                    onTap: () => context.push('/repo/${data.parentFullName}'),
                  ),
                AppCardItem(
                  leadingIcon: Icons.account_tree_outlined,
                  title: '默认分支',
                  subtitle: data.defaultBranch,
                  trailing:
                      Icon(Icons.chevron_right_rounded, color: t.textTertiary),
                  onTap: () => context.push('/repo/$owner/$name/branches'),
                ),
                AppCardItem(
                  leadingIcon: Icons.schedule_rounded,
                  title: '最近推送',
                  subtitle: formatTimeAgo(data.pushedAt ?? data.updatedAt),
                ),
                AppCardItem(
                  leadingIcon: Icons.people_outline_rounded,
                  title: '关注人数',
                  subtitle: '${formatCount(data.subscribersCount)} watchers',
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        );
      },
    );
  }
}

class _FilesTab extends ConsumerWidget {
  const _FilesTab({required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    return ref.watch(repoContentsProvider('$owner/$name')).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object e, StackTrace s) => EmptyState(
            icon: Icons.folder_off_outlined,
            title: '文件加载失败',
            message: '$e',
          ),
          data: (List<RepoContent> items) {
            final List<RepoContent> sorted = <RepoContent>[...items]
              ..sort((RepoContent a, RepoContent b) {
                if (a.isDir != b.isDir) return a.isDir ? -1 : 1;
                return a.name.toLowerCase().compareTo(b.name.toLowerCase());
              });
            return ListView(
              padding: const EdgeInsets.all(AppTokens.pagePadding),
              children: <Widget>[
                AppCardGroup(
                  children: <Widget>[
                    for (final RepoContent item in sorted.take(30))
                      AppCardItem(
                        leadingIcon: item.isDir
                            ? Icons.folder_rounded
                            : Icons.insert_drive_file_outlined,
                        title: item.name,
                        subtitle: item.isDir ? '目录' : '${item.size} B',
                        trailing: Icon(Icons.chevron_right_rounded,
                            color: t.textTertiary),
                        onTap: () {
                          if (item.isDir) {
                            context.push(
                              '/repo/$owner/$name/files'
                              '?path=${Uri.encodeComponent(item.path)}',
                            );
                          } else {
                            context.push(
                              '/blob/$owner/$name'
                              '?path=${Uri.encodeComponent(item.path)}',
                            );
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () =>
                      context.push('/repo/$owner/$name/files'),
                  icon: const Icon(Icons.folder_open_rounded, size: 18),
                  label: const Text('浏览全部文件'),
                ),
              ],
            );
          },
        );
  }
}

/// 提交 Tab
class _CommitsTab extends ConsumerWidget {
  const _CommitsTab({required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    return ref.watch(repoCommitsProvider('$owner/$name')).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object e, StackTrace s) => EmptyState(
              icon: Icons.commit_rounded, title: '提交加载失败', message: '$e'),
          data: (List<Commit> commits) {
            if (commits.isEmpty) {
              return const EmptyState(
                  icon: Icons.commit_rounded, title: '没有提交');
            }
            return ListView.separated(
              padding: const EdgeInsets.all(AppTokens.pagePadding),
              itemCount: commits.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (BuildContext context, int index) {
                if (index == commits.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: TextButton.icon(
                      onPressed: () => context
                          .push('/repo/$owner/$name/commits'),
                      icon: const Icon(Icons.list_rounded, size: 18),
                      label: const Text('查看全部提交'),
                    ),
                  );
                }
                final Commit commit = commits[index];
                return AppCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  onTap: () => context.push(
                      '/repo/$owner/$name/commit/${commit.sha}'),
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
                                height: 1.4,
                                fontWeight: FontWeight.w500,
                                color: t.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${commit.shortSha} · ${formatTimeAgo(commit.date)}',
                              style: TextStyle(
                                  fontSize: 11, color: t.textTertiary),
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
        );
  }
}

/// Issues Tab：open / closed / all 切换，全部可点
class _IssuesTab extends ConsumerStatefulWidget {
  const _IssuesTab({required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  ConsumerState<_IssuesTab> createState() => _IssuesTabState();
}

class _IssuesTabState extends ConsumerState<_IssuesTab> {
  String _state = 'open';

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final String key = '${widget.owner}/${widget.name}|$_state';
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: <Widget>[
              for (final MapEntry<String, String> entry
                  in const <String, String>{
                'open': 'Open',
                'closed': 'Closed',
                'all': 'All',
              }.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: AppChip(
                    label: entry.value,
                    selected: _state == entry.key,
                    onTap: () => setState(() => _state = entry.key),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ref.watch(repoIssuesProvider(key)).when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (Object e, StackTrace s) => EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Issues 加载失败',
                    message: '$e'),
                data: (List<Issue> issues) {
                  if (issues.isEmpty) {
                    return const EmptyState(
                        icon: Icons.error_outline_rounded, title: '没有 Issue');
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                    itemCount: issues.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (BuildContext context, int index) {
                      final Issue issue = issues[index];
                      return AppCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        onTap: () => context.push(
                            '/issue/${widget.owner}/${widget.name}/${issue.number}'),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              issue.state == 'open'
                                  ? Icons.error_outline_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 20,
                              color: issue.state == 'open'
                                  ? t.success
                                  : t.textTertiary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    issue.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 1.4,
                                      fontWeight: FontWeight.w500,
                                      color: t.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '#${issue.number} · ${issue.comments} comments'
                                    '${issue.isPullRequest ? ' · PR' : ''}',
                                    style: TextStyle(
                                        fontSize: 11, color: t.textTertiary),
                                  ),
                                ],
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
        ),
      ],
    );
  }
}

/// Release Tab
class _ReleasesTab extends ConsumerWidget {
  const _ReleasesTab({required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    return ref.watch(releasesProvider('$owner/$name')).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object e, StackTrace s) => EmptyState(
              icon: Icons.local_offer_outlined,
              title: 'Release 加载失败',
              message: '$e'),
          data: (List<Release> releases) {
            if (releases.isEmpty) {
              return const EmptyState(
                  icon: Icons.local_offer_outlined, title: '还没有 Release');
            }
            return ListView(
              padding: const EdgeInsets.all(AppTokens.pagePadding),
              children: <Widget>[
                AppCardGroup(
                  children: <Widget>[
                    for (final Release release in releases.take(10))
                      AppCardItem(
                        leadingIcon: Icons.local_offer_outlined,
                        title: release.name?.isNotEmpty == true
                            ? release.name!
                            : release.tagName,
                        subtitle:
                            '${release.tagName} · ${formatTimeAgo(release.publishedAt)}'
                            '${release.assets.isEmpty ? '' : ' · ${release.assets.length} 个文件'}',
                        trailing: Icon(Icons.chevron_right_rounded,
                            color: t.textTertiary),
                        onTap: () => context.push(
                          '/repo/$owner/$name/releases/${Uri.encodeComponent(release.tagName)}',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () =>
                      context.push('/repo/$owner/$name/releases'),
                  icon: const Icon(Icons.list_rounded, size: 18),
                  label: const Text('查看全部 Release'),
                ),
              ],
            );
          },
        );
  }
}

/// 指标条中的单项：图标 + 数值 + 说明
class _RepoStat extends StatelessWidget {
  const _RepoStat({
    required this.icon,
    required this.value,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(icon, size: 14, color: t.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: t.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(fontSize: 10.5, color: t.textTertiary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(width: 0.8, height: 22, color: color);
  }
}
