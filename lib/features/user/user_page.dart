import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/event.dart';
import '../../data/models/repository.dart';
import '../../data/models/user.dart';
import '../../state/app_state.dart';
import '../../state/current_user.dart';
import '../../state/local_store.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_label.dart';
import '../../widgets/markdown_view.dart';
import '../news/news_page.dart';
import '../../l10n/strings.dart';

final userProvider = FutureProvider.family<GithubUser, String>(
    (Ref ref, String login) => ref.watch(apiProvider).user(login));

/// 是否已跟随该用户
final userFollowingProvider = FutureProvider.family<bool, String>(
    (Ref ref, String login) => ref.watch(apiProvider).isFollowing(login));

/// 个人主页 README（仓库 `login/login`），没有则返回空串
final profileReadmeProvider = FutureProvider.family<String, String>(
    (Ref ref, String login) => ref.watch(apiProvider).readme(login, login));

class UserPage extends ConsumerStatefulWidget {
  const UserPage({super.key, required this.login});

  final String login;

  @override
  ConsumerState<UserPage> createState() => _UserPageState();
}

class _UserPageState extends ConsumerState<UserPage> {
  String _repoType = 'owner';
  String _repoSort = 'updated';
  bool _asc = false;

  static const Map<String, String> _types = <String, String>{
    'all': '全部',
    'owner': '自己的',
    'member': '会员',
  };

  static const Map<String, String> _sorts = <String, String>{
    'full_name': '名称',
    'created': '创建时间',
    'updated': '更新时间',
    'pushed': '推送时间',
  };

  @override
  Widget build(BuildContext context) {
    final S s = S.of(context);
    final AppTokens t = context.tokens;
    final String login = widget.login;
    final AsyncValue<GithubUser> user = ref.watch(userProvider(login));
    final bool following = ref.watch(userFollowingProvider(login)).value ?? false;
    final String? myLogin = ref.watch(currentUserProvider).value?.login;
    final bool isMe = myLogin != null && myLogin == login;
    final bool isOrg = user.value?.type == 'Organization';
    // 组织走专用页面（概览 / 版本库 / 成员 / 活动）
    if (isOrg) return OrgPage(login: login);
    final bool bookmarked = ref
        .watch(bookmarkProvider)
        .any((StorageEntry e) => e.fullName == login);

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(login),
          actions: <Widget>[
            if (!isMe && !isOrg)
              IconButton(
                tooltip: following ? '取消跟随' : '跟随',
                icon: Icon(
                  following
                      ? Icons.person_remove_alt_1_outlined
                      : Icons.person_add_alt_1_outlined,
                  color: following ? t.accent : null,
                ),
                onPressed: () async {
                  try {
                    await ref
                        .read(apiProvider)
                        .setFollowing(login, !following);
                    ref.invalidate(userFollowingProvider(login));
                    ref.invalidate(userProvider(login));
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('操作失败：$error')),
                    );
                  }
                },
              ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (String value) async {
                switch (value) {
                  case 'browser':
                    await launchUrl(
                      Uri.parse('https://github.com/$login'),
                      mode: LaunchMode.externalApplication,
                    );
                  case 'bookmark':
                    await ref.read(bookmarkProvider.notifier).toggle(
                          StorageEntry(
                            fullName: login,
                            kind: 'user',
                            time: DateTime.now(),
                            description: user.value?.name,
                          ),
                        );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(bookmarked ? '已取消收藏' : '已收藏'),
                        ),
                      );
                    }
                  case 'refresh':
                    ref.invalidate(userProvider(login));
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'browser',
                  child: Text('在浏览器中打开'),
                ),
                PopupMenuItem<String>(
                  value: 'bookmark',
                  child: Text(bookmarked ? '取消收藏' : '收藏用户'),
                ),
                const PopupMenuItem<String>(
                  value: 'refresh',
                  child: Text('刷新'),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: <Widget>[
              Tab(text: s.overview),
              Tab(text: s.repos),
              Tab(text: s.starred),
              Tab(text: s.activity),
              Tab(text: s.relations),
            ],
          ),
        ),
        body: user.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object error, StackTrace stack) => EmptyState(
            icon: Icons.person_off_outlined,
            title: '用户加载失败',
            message: '$error',
            actionLabel: '重试',
            onAction: () => ref.invalidate(userProvider(login)),
          ),
          data: (GithubUser data) => TabBarView(
            children: <Widget>[
              _ProfileOverview(user: data),
              _RepoFeed(
                key: ValueKey<String>('repo-$_repoType-$_repoSort-$_asc'),
                header: _RepoFilterBar(
                  type: _repoType,
                  sort: _repoSort,
                  ascending: _asc,
                  types: _types,
                  sorts: _sorts,
                  onType: (String value) => setState(() => _repoType = value),
                  onSort: (String value) => setState(() => _repoSort = value),
                  onDirection: () => setState(() => _asc = !_asc),
                ),
                fetch: (int page) => ref.read(apiProvider).userRepos(
                      login,
                      page: page,
                      type: _repoType,
                      sort: _repoSort,
                      direction: _asc ? 'asc' : 'desc',
                    ),
              ),
              _RepoFeed(
                key: const ValueKey<String>('starred'),
                fetch: (int page) =>
                    ref.read(apiProvider).starredRepos(login, page: page),
              ),
              _EventFeed(login: login),
              _RelationFeed(login: login),
            ],
          ),
        ),
      ),
    );
  }
}

/// 概览：资料卡 + 数据 + 简介
class _ProfileOverview extends ConsumerWidget {
  const _ProfileOverview({required this.user, this.showReadme = true});

  final GithubUser user;
  final bool showReadme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final bool isOrg = user.type == 'Organization';
    return ListView(
      padding: const EdgeInsets.all(AppTokens.pagePadding),
      children: <Widget>[
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  AppAvatar(
                    url: user.avatarUrl,
                    login: user.login,
                    size: 64,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          user.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: t.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '@${user.login}',
                          style: TextStyle(fontSize: 12, color: t.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (user.bio?.isNotEmpty == true) ...<Widget>[
                const SizedBox(height: 14),
                Text(
                  user.bio!,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: t.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  AppChip(label: '${formatCount(user.followers)} followers'),
                  if (!isOrg)
                    AppChip(label: '${formatCount(user.following)} following'),
                  AppChip(label: '${formatCount(user.publicRepos)} repos'),
                  if (user.location?.isNotEmpty == true)
                    AppChip(label: user.location!),
                  if (user.company?.isNotEmpty == true)
                    AppChip(label: user.company!),
                ],
              ),
            ],
          ),
        ),
        if (user.blog?.isNotEmpty == true) ...<Widget>[
          const SizedBox(height: AppTokens.sectionGap),
          const SectionLabel('链接'),
          AppCardGroup(
            children: <Widget>[
              AppCardItem(
                leadingIcon: Icons.link_rounded,
                title: isOrg ? '网站' : '个人站点',
                subtitle: user.blog!,
                trailing: Icon(Icons.open_in_new_rounded,
                    size: 18, color: t.textTertiary),
                onTap: () => launchUrl(
                  Uri.parse(user.blog!.startsWith('http')
                      ? user.blog!
                      : 'https://${user.blog}'),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ],
          ),
        ],
        if (showReadme) ...<Widget>[
        const SizedBox(height: AppTokens.sectionGap),
        const SectionLabel('README', hint: '来自同名仓库'),
        ref.watch(profileReadmeProvider(user.login)).when(
              loading: () => const AppCard(
                child: SizedBox(
                  height: 60,
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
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
              data: (String markdown) => markdown.trim().isEmpty
                  ? AppCard(
                      child: Text(
                        '这个用户没有个人 README。',
                        style:
                            TextStyle(fontSize: 13, color: t.textSecondary),
                      ),
                    )
                  : AppCard(
                      child: MarkdownView(
                        data: markdown,
                        repoFullName: '${user.login}/${user.login}',
                      ),
                    ),
            ),
        ],
      ],
    );
  }
}

final orgMembersProvider =
    FutureProvider.family<List<GithubUser>, String>((Ref ref, String org) =>
        ref.watch(apiProvider).orgMembers(org));

final orgEventsProvider =
    FutureProvider.family<List<GithubEvent>, String>((Ref ref, String org) =>
        ref.watch(apiProvider).orgEvents(org));

/// 组织主页：概览 / 版本库 / 成员 / 活动
class OrgPage extends ConsumerWidget {
  const OrgPage({super.key, required this.login});

  final String login;

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    final AsyncValue<GithubUser> user = ref.watch(userProvider(login));
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(login),
          actions: <Widget>[
            IconButton(
              tooltip: '在浏览器中打开',
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () => launchUrl(
                Uri.parse('https://github.com/$login'),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: <Widget>[
              Tab(text: '概览'),
              Tab(text: '版本库'),
              Tab(text: '成员'),
              Tab(text: '活动'),
            ],
          ),
        ),
        body: user.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object error, StackTrace stack) => EmptyState(
            icon: Icons.cloud_off_rounded,
            title: '组织加载失败',
            message: '$error',
            actionLabel: '重试',
            onAction: () => ref.invalidate(userProvider(login)),
          ),
          data: (GithubUser data) => TabBarView(
            children: <Widget>[
              _ProfileOverview(user: data, showReadme: false),
              _RepoFeed(
                fetch: (int page) =>
                    ref.read(apiProvider).userRepos(login, page: page, type: 'all'),
              ),
              _OrgMembers(login: login),
              _OrgEvents(login: login),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrgMembers extends ConsumerWidget {
  const _OrgMembers({required this.login});

  final String login;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<List<GithubUser>> members =
        ref.watch(orgMembersProvider(login));
    return members.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stack) => EmptyState(
        icon: Icons.cloud_off_rounded,
        title: '成员加载失败',
        message: '$error',
        actionLabel: '重试',
        onAction: () => ref.invalidate(orgMembersProvider(login)),
      ),
      data: (List<GithubUser> list) {
        if (list.isEmpty) {
          return const EmptyState(
            icon: Icons.people_outline_rounded,
            title: '成员不可见',
            message: '组织的成员列表可能是私有的。',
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
                  AppAvatar(url: user.avatarUrl, login: user.login, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      user.login,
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
    );
  }
}

class _OrgEvents extends ConsumerWidget {
  const _OrgEvents({required this.login});

  final String login;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<GithubEvent>> events =
        ref.watch(orgEventsProvider(login));
    return events.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stack) => EmptyState(
        icon: Icons.cloud_off_rounded,
        title: '活动加载失败',
        message: '$error',
        actionLabel: '重试',
        onAction: () => ref.invalidate(orgEventsProvider(login)),
      ),
      data: (List<GithubEvent> list) => list.isEmpty
          ? const EmptyState(icon: Icons.history_rounded, title: '暂无公开活动')
          : ListView.builder(
              padding: const EdgeInsets.all(AppTokens.pagePadding),
              itemCount: list.length,
              itemBuilder: (BuildContext context, int index) =>
                  EventCard(event: list[index]),
            ),
    );
  }
}

/// 仓库列表（分页 + 可选筛选头）
class _RepoFeed extends StatefulWidget {
  const _RepoFeed({super.key, required this.fetch, this.header});

  final Future<List<Repository>> Function(int page) fetch;
  final Widget? header;

  @override
  State<_RepoFeed> createState() => _RepoFeedState();
}

/// 筛选栏：类型下拉 + 排序下拉 + 正反序切换（三段等宽，避免拥挤与重复箭头）
class _RepoFilterBar extends StatelessWidget {
  const _RepoFilterBar({
    required this.type,
    required this.sort,
    required this.ascending,
    required this.types,
    required this.sorts,
    required this.onType,
    required this.onSort,
    required this.onDirection,
  });

  final String type;
  final String sort;
  final bool ascending;
  final Map<String, String> types;
  final Map<String, String> sorts;
  final ValueChanged<String> onType;
  final ValueChanged<String> onSort;
  final VoidCallback onDirection;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _FilterButton(
            icon: Icons.filter_alt_outlined,
            value: types[type] ?? type,
            menu: types,
            selected: type,
            onSelected: onType,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FilterButton(
            icon: Icons.sort_rounded,
            value: sorts[sort] ?? sort,
            menu: sorts,
            selected: sort,
            onSelected: onSort,
          ),
        ),
        const SizedBox(width: 8),
        _DirectionButton(ascending: ascending, onTap: onDirection),
      ],
    );
  }
}

/// 带边框的筛选按钮：左图标 + 当前值 + 下拉箭头
class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.icon,
    required this.value,
    required this.menu,
    required this.selected,
    required this.onSelected,
  });

  final IconData icon;
  final String value;
  final Map<String, String> menu;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return PopupMenuButton<String>(
      tooltip: value,
      position: PopupMenuPosition.under,
      onSelected: onSelected,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        for (final MapEntry<String, String> entry in menu.entries)
          CheckedPopupMenuItem<String>(
            value: entry.key,
            checked: entry.key == selected,
            child: Text(entry.value),
          ),
      ],
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: t.cardFill,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: t.cardBorder, width: t.borderWidth),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 15, color: t.textSecondary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: t.textPrimary,
                ),
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded,
                size: 18, color: t.textTertiary),
          ],
        ),
      ),
    );
  }
}

/// 正反序切换按钮（独立方块，不再和排序文字挤在一起）
class _DirectionButton extends StatelessWidget {
  const _DirectionButton({required this.ascending, required this.onTap});

  final bool ascending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Tooltip(
      message: ascending ? '正序' : '倒序',
      child: Material(
        color: t.cardFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: t.cardBorder, width: t.borderWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              ascending
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              size: 18,
              color: t.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RepoFeedState extends State<_RepoFeed> {
  final List<Repository> _items = <Repository>[];
  final ScrollController _scroll = ScrollController();
  int _page = 0;
  bool _loading = false;
  bool _hasMore = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        _load();
      }
    });
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading || !_hasMore) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<Repository> page = await widget.fetch(_page + 1);
      if (!mounted) return;
      setState(() {
        _items.addAll(page);
        _page += 1;
        _hasMore = page.length >= 30;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty && _error != null) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: '加载失败',
        message: '$_error',
        actionLabel: '重试',
        onAction: _load,
      );
    }
    return Column(
      children: <Widget>[
        if (widget.header != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: widget.header!,
          ),
        Expanded(
          child: _items.isEmpty
              ? const EmptyState(
                  icon: Icons.folder_open_rounded,
                  title: '没有仓库',
                )
              : ListView.separated(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: _items.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (BuildContext context, int index) {
                    if (index == _items.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Center(
                          child: _loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : Text(
                                  _hasMore ? '上滑加载更多' : '没有更多了',
                                  style: TextStyle(
                                      fontSize: 12, color: t.textTertiary),
                                ),
                        ),
                      );
                    }
                    final Repository repo = _items[index];
                    return AppCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => context
                          .push('/repo/${repo.ownerLogin}/${repo.name}'),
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
                                  repo.name,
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
                            const SizedBox(height: 8),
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
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              if (repo.language != null)
                                AppChip(label: repo.language!),
                              AppChip(
                                  label: '★ ${formatCount(repo.stargazersCount)}'),
                              AppChip(
                                  label: '⑂ ${formatCount(repo.forksCount)}'),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// 活动
class _EventFeed extends StatefulWidget {
  const _EventFeed({required this.login});

  final String login;

  @override
  State<_EventFeed> createState() => _EventFeedState();
}

class _EventFeedState extends State<_EventFeed> {
  final List<GithubEvent> _items = <GithubEvent>[];
  int _page = 0;
  bool _loading = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading || !_hasMore) return;
    setState(() => _loading = true);
    try {
      final List<GithubEvent> page = await ProviderScope.containerOf(context)
          .read(apiProvider)
          .userEvents(widget.login, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _items.addAll(page);
        _page += 1;
        _hasMore = page.length >= 30;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty) {
      return const EmptyState(
        icon: Icons.history_rounded,
        title: '暂无公开活动',
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification n) {
        if (n.metrics.pixels > n.metrics.maxScrollExtent - 300) _load();
        return false;
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        itemCount: _items.length + 1,
        itemBuilder: (BuildContext context, int index) {
          if (index == _items.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(
                        _hasMore ? '上滑加载更多' : '没有更多了',
                        style: TextStyle(
                            fontSize: 12,
                            color: context.tokens.textTertiary),
                      ),
              ),
            );
          }
          return EventCard(event: _items[index]);
        },
      ),
    );
  }
}

/// 关注 / 粉丝
class _RelationFeed extends ConsumerStatefulWidget {
  const _RelationFeed({required this.login});

  final String login;

  @override
  ConsumerState<_RelationFeed> createState() => _RelationFeedState();
}

class _RelationFeedState extends ConsumerState<_RelationFeed> {
  bool _followers = true;
  final List<GithubUser> _items = <GithubUser>[];
  bool _loading = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    if (reset) {
      setState(() {
        _items.clear();
        _hasMore = true;
      });
    }
    if (!_hasMore) return;
    setState(() => _loading = true);
    try {
      final api = ref.read(apiProvider);
      final List<GithubUser> page = _followers
          ? await api.followers(widget.login)
          : await api.following(widget.login);
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(page);
        _loading = false;
        _hasMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: <Widget>[
              AppChip(
                label: '粉丝',
                selected: _followers,
                onTap: () {
                  setState(() => _followers = true);
                  _load(reset: true);
                },
              ),
              const SizedBox(width: 8),
              AppChip(
                label: '关注',
                selected: !_followers,
                onTap: () {
                  setState(() => _followers = false);
                  _load(reset: true);
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: _items.isEmpty
              ? (_loading
                  ? const Center(child: CircularProgressIndicator())
                  : const EmptyState(
                      icon: Icons.people_outline_rounded,
                      title: '列表为空',
                    ))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (BuildContext context, int index) {
                    final GithubUser user = _items[index];
                    return AppCard(
                      padding: const EdgeInsets.all(12),
                      onTap: () => context.push('/user/${user.login}'),
                      child: Row(
                        children: <Widget>[
                          AppAvatar(
                            url: user.avatarUrl,
                            login: user.login,
                            size: 36,
                          ),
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
                ),
        ),
      ],
    );
  }
}
