import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/user.dart';
import '../state/app_state.dart';
import '../state/current_user.dart';
import '../theme/app_tokens.dart';
import '../widgets/app_avatar.dart';
import '../l10n/strings.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child, required this.title});

  final Widget child;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final S s = S.of(context);
    final String title = switch (this.title) {
      'news' => s.news,
      'search' => s.search,
      final String other => other,
    };
    return Scaffold(
      appBar: AppBar(
        leading: Builder(
          builder: (BuildContext context) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Text(title),
      ),
      drawer: _AppDrawer(),
      body: child,
    );
  }
}

class _AppDrawer extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final S s = S.of(context);
    final GithubUser? me = ref.watch(currentUserProvider).value;
    final bool loggedIn = me != null;
    final String login = me?.login ?? '';

    void go(String path) {
      Navigator.of(context).pop();
      context.go(path);
    }

    void push(String path) {
      Navigator.of(context).pop();
      context.push(path);
    }

    Widget item({
      required IconData icon,
      required String label,
      required VoidCallback onTap,
      bool selected = false,
    }) {
      return _DrawerRow(
        icon: icon,
        label: label,
        selected: selected,
        onTap: onTap,
      );
    }

    return Drawer(
      backgroundColor: t.cardFill,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            _DrawerHeader(),
            const Divider(indent: 16, endIndent: 16),
            _DrawerSection(s.groupMine),
            item(
              icon: Icons.person_outline_rounded,
              label: s.profile,
              onTap: () => push(loggedIn ? '/user/$login' : '/login'),
            ),
            item(
              icon: Icons.notifications_none_rounded,
              label: s.notifications,
              onTap: () => push('/notifications'),
            ),
            item(
              icon: Icons.error_outline_rounded,
              label: s.myIssues,
              onTap: () => push(loggedIn ? '/my-issues' : '/login'),
            ),
            item(
              icon: Icons.home_outlined,
              label: s.news,
              selected: true,
              onTap: () => go('/'),
            ),
            _DrawerSection(s.groupRepos),
            item(
              icon: Icons.folder_outlined,
              label: s.myRepos,
              onTap: () => push(loggedIn ? '/repos/$login' : '/login'),
            ),
            item(
              icon: Icons.star_border_rounded,
              label: s.starredRepos,
              onTap: () =>
                  push(loggedIn ? '/repos/$login?starred=1' : '/login'),
            ),
            item(
              icon: Icons.bookmark_border_rounded,
              label: s.bookmarks,
              onTap: () => push('/bookmarks'),
            ),
            _DrawerSection(s.groupDiscover),
            item(
              icon: Icons.search_rounded,
              label: s.search,
              onTap: () => push('/search'),
            ),
            item(
              icon: Icons.trending_up_rounded,
              label: s.trending,
              onTap: () => push('/trending'),
            ),
            item(
              icon: Icons.public_rounded,
              label: s.publicEvents,
              onTap: () => push('/public-events'),
            ),
            _DrawerSection(s.groupOther),
            item(
              icon: Icons.tune_rounded,
              label: s.settings,
              onTap: () => push('/settings'),
            ),
            item(
              icon: Icons.info_outline_rounded,
              label: s.about,
              onTap: () => push('/about'),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Text(
                'OpenHub · GPL-3.0',
                style: TextStyle(fontSize: 11, color: Color(0xFF9E9E9E)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 抽屉分组标题
class _DrawerSection extends StatelessWidget {
  const _DrawerSection(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: t.textTertiary,
        ),
      ),
    );
  }
}

/// 抽屉行：40 高，选中态用 accent 12% 底 + accent 文字
class _DrawerRow extends StatelessWidget {
  const _DrawerRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final Color fg = selected ? t.accent : t.textPrimary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected ? t.accentSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: <Widget>[
                Icon(icon,
                    size: 20,
                    color: selected ? t.accent : t.textSecondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 抽屉头部：登录后显示 GitHub 用户名 + 头像，点击打开 GitHub 主页；
/// 未登录时显示 App 图标并引导登录。
class _DrawerHeader extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<GithubUser?> user = ref.watch(currentUserProvider);
    final String? token = ref.watch(sessionProvider);
    final bool mock = ref.watch(apiProvider).isMock;
    final GithubUser? account = user.value;

    final Widget avatar;
    final String title;
    final String subtitle;
    if (account != null) {
      avatar = AppAvatar(
        url: account.avatarUrl,
        login: account.login,
        size: 44,
      );
      title = account.displayName;
      subtitle = '@${account.login}';
    } else {
      avatar = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(
          'assets/images/app_icon.png',
          width: 44,
          height: 44,
          fit: BoxFit.cover,
        ),
      );
      title = 'OpenHub';
      subtitle = mock
          ? 'Mock 数据 · 未登录'
          : (token == null || token.isEmpty ? '未登录 · 点这里登录' : '正在读取账号…');
    }

    Future<void> openProfile() async {
      final api = ref.read(apiProvider);
      final String? token = ref.read(sessionProvider);
      GithubUser? me = ref.read(currentUserProvider).value;
      // 头部刚渲染、/user 还没回来时点进来：补一次请求，避免误跳到登录页
      if (me == null && (api.isMock || (token?.isNotEmpty ?? false))) {
        try {
          me = await api.me();
        } catch (_) {}
      }
      if (!context.mounted) return;
      Navigator.of(context).pop();
      context.push(me == null ? '/login' : '/user/${me.login}');
    }

    return InkWell(
      onTap: openProfile,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
        child: Row(
          children: <Widget>[
            avatar,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: t.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: t.textSecondary),
                  ),
                ],
              ),
            ),
            if (account != null)
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: t.textTertiary),
          ],
        ),
      ),
    );
  }
}
