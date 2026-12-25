import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';

/// 极简多语言：中英两套文案，按设置里的语言切换。
class S {
  const S(this._zh);

  final bool _zh;

  static S of(BuildContext context) {
    final bool zh = Localizations.localeOf(context).languageCode != 'en';
    return S(zh);
  }

  String _v(String zh, String en) => _zh ? zh : en;

  // 抽屉 / 通用
  String get news => _v('动态', 'News');
  String get trending => _v('趋势版本库', 'Trending');
  String get search => _v('搜索', 'Search');
  String get settings => _v('设置', 'Settings');
  String get about => _v('关于', 'About');
  String get notifications => _v('通知', 'Notifications');
  String get profile => _v('主页', 'Profile');
  String get myRepos => _v('我的版本库', 'My repositories');
  String get starredRepos => _v('星标版本库', 'Starred');
  String get myIssues => _v('问题', 'Issues');
  String get bookmarks => _v('书签', 'Bookmarks');
  String get publicEvents => _v('全球动态', 'Public activity');
  String get signOut => _v('登出', 'Sign out');
  String get login => _v('登录', 'Sign in');
  String get notLoggedIn => _v('未登录', 'Not signed in');
  String get groupMine => _v('我的', 'Mine');
  String get groupRepos => _v('版本库', 'Repositories');
  String get groupDiscover => _v('发现', 'Discover');
  String get groupOther => _v('其它', 'Other');

  // 仓库页
  String get overview => _v('概览', 'Overview');
  String get files => _v('文件', 'Files');
  String get commits => _v('提交', 'Commits');
  String get issues => _v('问题', 'Issues');
  String get releases => _v('已发布版本', 'Releases');
  String get readme => _v('README', 'README');
  String get info => _v('信息', 'Info');
  String get defaultBranch => _v('默认分支', 'Default branch');
  String get lastPush => _v('最近推送', 'Last push');
  String get watchers => _v('关注者', 'Watchers');
  String get noReadme => _v('这个仓库没有 README。', 'This repository has no README.');
  String get browseAllFiles => _v('浏览全部文件', 'Browse all files');
  String get viewAllCommits => _v('查看全部提交', 'All commits');
  String get viewAllReleases => _v('查看全部 Release', 'All releases');
  String get all => _v('全部', 'All');
  String get emptyDir => _v('这里是空目录', 'Empty directory');
  String get folder => _v('目录', 'Folder');

  // Issue
  String get openState => _v('开启', 'Open');
  String get closedState => _v('已关闭', 'Closed');
  String get comments => _v('评论', 'comments');
  String get noIssues => _v('没有问题', 'No issues');

  // 用户页
  String get followers => _v('跟随者', 'Followers');
  String get following => _v('跟随', 'Following');
  String get repos => _v('版本库', 'Repositories');
  String get starred => _v('星标', 'Starred');
  String get activity => _v('活动', 'Activity');
  String get relations => _v('关系', 'Relations');
  String get followersCount => _v('跟随者', 'followers');
  String get followingCount => _v('跟随', 'following');
  String get reposCount => _v('版本库', 'repos');
  String get openInBrowser => _v('在浏览器中打开', 'Open in browser');
  String get bookmarkUser => _v('收藏用户', 'Bookmark user');
  String get unbookmarkUser => _v('取消收藏', 'Remove bookmark');
  String get refresh => _v('刷新', 'Refresh');
  String get sort => _v('排序', 'Sort');
  String get typeAll => _v('全部', 'All');
  String get typeSource => _v('原创', 'Sources');
  String get typeFork => _v('版本库分支', 'Forks');
  String get sortUpdated => _v('最近更新', 'Recently updated');
  String get sortPushed => _v('最近推送', 'Recently pushed');
  String get sortCreated => _v('创建时间', 'Newest');
  String get sortName => _v('名称', 'Name');
  String get noMore => _v('没有更多了', 'No more');
  String get scrollForMore => _v('上滑加载更多', 'Scroll for more');

  // 设置
  String get appearance => _v('外观', 'Appearance');
  String get themeSystem => _v('跟随系统', 'System');
  String get themeLight => _v('浅色', 'Light');
  String get themeDark => _v('深色', 'Dark');
  String get accentColor => _v('主题强调色', 'Accent color');
  String get accentHint => _v('只用于主操作与选中态', 'Used for primary actions and selection only');
  String get startPage => _v('起始页面', 'Start page');
  String get startPageHint => _v('下次打开生效', 'Applies on next launch');
  String get downloadSection => _v('下载与加速', 'Downloads');
  String get systemDownloader => _v('使用系统默认下载器', 'Use system downloader');
  String get mirrorDownload => _v('镜像加速下载', 'Mirror acceleration');
  String get chooseMirror => _v('选择镜像站', 'Choose mirror');
  String get network => _v('网络', 'Network');
  String get disableImages => _v('禁用网络图片', 'Disable network images');
  String get language => _v('语言', 'Language');
  String get followSystem => _v('跟随系统', 'Follow system');

  // 空态 / 错误
  String get loadFailed => _v('加载失败', 'Failed to load');
  String get retry => _v('重试', 'Retry');
  String get notLoggedInTitle => _v('还没登录', 'Not signed in yet');
  String get goLogin => _v('去登录', 'Sign in');
  String get noActivity => _v('还没有动态', 'No activity yet');
}

/// 语言设置：zh / en / system
final Provider<Locale?> localeProvider = Provider<Locale?>((Ref ref) {
  final String code = ref.watch(languageProvider);
  if (code == 'zh') return const Locale('zh');
  if (code == 'en') return const Locale('en');
  return null;
});
