import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/login/login_page.dart';
import '../features/login/oauth_login_page.dart';
import '../features/about/about_page.dart';
import '../features/accounts/accounts_page.dart';
import '../features/blob/blob_page.dart';
import '../features/bookmarks/bookmarks_page.dart';
import '../features/news/news_page.dart';
import '../features/news/public_events_page.dart';
import '../features/issue/issue_page.dart';
import '../features/issue/new_issue_page.dart';
import '../features/issue/my_issues_page.dart';
import '../features/repo/repo_list_page.dart';
import '../features/repo/branches_page.dart';
import '../features/repo/commits_page.dart';
import '../features/repo/commit_detail_page.dart';
import '../features/repo/files_page.dart';
import '../features/repo/releases_page.dart';
import '../features/repo/repo_people_page.dart';
import '../features/repo/repo_manage_page.dart';
import '../features/repo/repo_events_page.dart';
import '../features/repo/repo_wiki_page.dart';
import '../features/notifications/notifications_page.dart';
import '../features/repo/repo_page.dart';
import '../features/search/search_page.dart';
import '../features/settings/settings_page.dart';
import '../features/trending/trending_page.dart';
import '../features/user/user_page.dart';
import '../features/user/followers_page.dart';
import '../state/app_state.dart';
import '../state/accounts.dart';
import 'app_shell.dart';

final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  // 只有显式开启 SCREENSHOT_ROUTE 时，INITIAL_ROUTE 才生效。
  // 这样常规 debug/release 包永远从首页启动，不会因为某次截图构建而落在内页。
  const bool useScreenshotRoute =
      bool.fromEnvironment('SCREENSHOT_ROUTE', defaultValue: false);
  const String screenshotRoute =
      String.fromEnvironment('INITIAL_ROUTE', defaultValue: '/');
  final String startKey = ref.read(settingsProvider).startPage;
  final accounts = ref.read(accountsProvider).items;
  final String login = accounts.isEmpty ? '' : accounts.first.login;
  final String startPage = resolveStartRoute(startKey, login);
  return GoRouter(
    initialLocation: (useScreenshotRoute && screenshotRoute.isNotEmpty)
        ? screenshotRoute
        : (startPage.isEmpty ? '/' : startPage),
    routes: <RouteBase>[
      ShellRoute(
        builder: (BuildContext context, GoRouterState state, Widget child) {
          return AppShell(title: _titleFor(state.uri.path), child: child);
        },
        routes: <RouteBase>[
          GoRoute(
            path: '/',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const NoTransitionPage<void>(child: NewsPage()),
          ),
        ],
      ),
      GoRoute(
        path: '/login',
        builder: (BuildContext context, GoRouterState state) =>
            const LoginPage(),
      ),
      GoRoute(
        path: '/login/oauth',
        builder: (BuildContext context, GoRouterState state) =>
            const OAuthLoginPage(),
      ),
      GoRoute(
        path: '/settings',
        builder: (BuildContext context, GoRouterState state) =>
            const SettingsPage(),
      ),
      GoRoute(
        path: '/accounts',
        builder: (BuildContext context, GoRouterState state) =>
            const AccountsPage(),
      ),
      GoRoute(
        path: '/trending',
        builder: (BuildContext context, GoRouterState state) =>
            const TrendingPage(),
      ),
      GoRoute(
        path: '/search',
        builder: (BuildContext context, GoRouterState state) =>
            const SearchPage(),
      ),
      GoRoute(
        path: '/user/:login',
        builder: (BuildContext context, GoRouterState state) =>
            UserPage(login: state.pathParameters['login'] ?? ''),
      ),
      GoRoute(
        path: '/org/:login',
        builder: (BuildContext context, GoRouterState state) =>
            OrgPage(login: state.pathParameters['login'] ?? ''),
      ),
      GoRoute(
        path: '/notifications',
        builder: (BuildContext context, GoRouterState state) =>
            const NotificationsPage(),
      ),
      GoRoute(
        path: '/about',
        builder: (BuildContext context, GoRouterState state) =>
            const AboutPage(),
      ),
      GoRoute(
        path: '/bookmarks',
        builder: (BuildContext context, GoRouterState state) =>
            const BookmarksPage(),
      ),
      GoRoute(
        path: '/blob/:owner/:name',
        builder: (BuildContext context, GoRouterState state) => BlobPage(
          args: BlobArgs(
            state.pathParameters['owner'] ?? '',
            state.pathParameters['name'] ?? '',
            state.uri.queryParameters['path'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/user/:login/followers',
        builder: (BuildContext context, GoRouterState state) => FollowersPage(
          args: FollowArgs(state.pathParameters['login'] ?? '', true),
        ),
      ),
      GoRoute(
        path: '/user/:login/following',
        builder: (BuildContext context, GoRouterState state) => FollowersPage(
          args: FollowArgs(state.pathParameters['login'] ?? '', false),
        ),
      ),
      GoRoute(
        path: '/issue/:owner/:name/:number',
        builder: (BuildContext context, GoRouterState state) => IssuePage(
          args: IssueArgs(
            state.pathParameters['owner'] ?? '',
            state.pathParameters['name'] ?? '',
            int.tryParse(state.pathParameters['number'] ?? '') ?? 0,
          ),
        ),
      ),
      GoRoute(
        path: '/new-issue/:owner/:name',
        builder: (BuildContext context, GoRouterState state) => NewIssuePage(
          owner: state.pathParameters['owner'] ?? '',
          name: state.pathParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '/my-issues',
        builder: (BuildContext context, GoRouterState state) =>
            const MyIssuesPage(),
      ),
      GoRoute(
        path: '/public-events',
        builder: (BuildContext context, GoRouterState state) =>
            const PublicEventsPage(),
      ),
      GoRoute(
        path: '/repos/:login',
        builder: (BuildContext context, GoRouterState state) => RepoListPage(
          args: RepoListArgs(
            state.pathParameters['login'] ?? '',
            starred: state.uri.queryParameters['starred'] == '1',
          ),
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name',
        builder: (BuildContext context, GoRouterState state) => RepoPage(
          owner: state.pathParameters['owner'] ?? '',
          name: state.pathParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/files',
        builder: (BuildContext context, GoRouterState state) => FilesPage(
          args: FilesArgs(
            state.pathParameters['owner'] ?? '',
            state.pathParameters['name'] ?? '',
            state.uri.queryParameters['path'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/branches',
        builder: (BuildContext context, GoRouterState state) => BranchesPage(
          owner: state.pathParameters['owner'] ?? '',
          name: state.pathParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/commits',
        builder: (BuildContext context, GoRouterState state) => CommitsPage(
          args: CommitsArgs(
            state.pathParameters['owner'] ?? '',
            state.pathParameters['name'] ?? '',
            state.uri.queryParameters['branch'],
          ),
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/commit/:sha',
        builder: (BuildContext context, GoRouterState state) => CommitDetailPage(
          args: CommitArgs(
            state.pathParameters['owner'] ?? '',
            state.pathParameters['name'] ?? '',
            state.pathParameters['sha'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/releases',
        builder: (BuildContext context, GoRouterState state) => ReleasesPage(
          owner: state.pathParameters['owner'] ?? '',
          name: state.pathParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/releases/:tag',
        builder: (BuildContext context, GoRouterState state) => ReleaseDetailPage(
          owner: state.pathParameters['owner'] ?? '',
          name: state.pathParameters['name'] ?? '',
          tag: state.pathParameters['tag'] ?? '',
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/stargazers',
        builder: (BuildContext context, GoRouterState state) => RepoPeoplePage(
          args: RepoPeopleArgs(
            state.pathParameters['owner'] ?? '',
            state.pathParameters['name'] ?? '',
            RepoPeopleKind.stargazers,
          ),
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/manage',
        builder: (BuildContext context, GoRouterState state) => RepoManagePage(
          owner: state.pathParameters['owner'] ?? '',
          name: state.pathParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/events',
        builder: (BuildContext context, GoRouterState state) => RepoEventsPage(
          owner: state.pathParameters['owner'] ?? '',
          name: state.pathParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/wiki',
        builder: (BuildContext context, GoRouterState state) => RepoWikiPage(
          owner: state.pathParameters['owner'] ?? '',
          name: state.pathParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/wiki/:slug',
        builder: (BuildContext context, GoRouterState state) => WikiArticlePage(
          owner: state.pathParameters['owner'] ?? '',
          name: state.pathParameters['name'] ?? '',
          slug: state.pathParameters['slug'] ?? '',
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/subscribers',
        builder: (BuildContext context, GoRouterState state) => RepoPeoplePage(
          args: RepoPeopleArgs(
            state.pathParameters['owner'] ?? '',
            state.pathParameters['name'] ?? '',
            RepoPeopleKind.subscribers,
          ),
        ),
      ),
      GoRoute(
        path: '/repo/:owner/:name/forks',
        builder: (BuildContext context, GoRouterState state) => RepoForksPage(
          owner: state.pathParameters['owner'] ?? '',
          name: state.pathParameters['name'] ?? '',
        ),
      ),
    ],
  );
});

String _titleFor(String path) {
  if (path.startsWith('/search')) return 'search';
  return 'news';
}
