import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api/github_api.dart';
import '../theme/app_tokens.dart';

/// main() 里注入的 SharedPreferences 实例。
final Provider<SharedPreferences> prefsProvider =
    Provider<SharedPreferences>((Ref ref) {
  throw UnimplementedError('prefsProvider must be overridden in main()');
});

@immutable
class AppearanceState {
  const AppearanceState({this.mode = ThemeMode.system, this.accent = AppTokens.accentSeed});

  final ThemeMode mode;
  final Color accent;

  AppearanceState copyWith({ThemeMode? mode, Color? accent}) =>
      AppearanceState(mode: mode ?? this.mode, accent: accent ?? this.accent);
}

class AppearanceController extends Notifier<AppearanceState> {
  static const String _kMode = 'openhub.theme_mode';
  static const String _kAccent = 'openhub.accent';

  @override
  AppearanceState build() {
    final SharedPreferences prefs = ref.read(prefsProvider);
    // 截图走查用：--dart-define=THEME=dark 可强制深色
    final String forced = const String.fromEnvironment('THEME');
    if (forced == 'dark') {
      return AppearanceState(mode: ThemeMode.dark);
    }
    if (forced == 'light') {
      return AppearanceState(mode: ThemeMode.light);
    }
    final int modeIndex = prefs.getInt(_kMode) ?? ThemeMode.system.index;
    final int accentValue = prefs.getInt(_kAccent) ?? AppTokens.accentSeed.toARGB32();
    return AppearanceState(
      mode: ThemeMode.values[modeIndex.clamp(0, ThemeMode.values.length - 1)],
      accent: Color(accentValue),
    );
  }

  Future<void> setMode(ThemeMode mode) async {
    state = state.copyWith(mode: mode);
    await ref.read(prefsProvider).setInt(_kMode, mode.index);
  }

  Future<void> setAccent(Color accent) async {
    state = state.copyWith(accent: accent);
    await ref.read(prefsProvider).setInt(_kAccent, accent.toARGB32());
  }
}

final NotifierProvider<AppearanceController, AppearanceState>
    appearanceProvider =
    NotifierProvider<AppearanceController, AppearanceState>(
  AppearanceController.new,
);

/// 登录态：token 存在 SharedPreferences 里；mock 模式下不需要 token。
class SessionController extends Notifier<String?> {
  static const String _kToken = 'openhub.token';

  @override
  String? build() => ref.read(prefsProvider).getString(_kToken);

  Future<void> signIn(String token) async {
    final String value = token.trim();
    await ref.read(prefsProvider).setString(_kToken, value);
    state = value;
  }

  Future<void> signOut() async {
    await ref.read(prefsProvider).remove(_kToken);
    state = null;
  }
}

final NotifierProvider<SessionController, String?> sessionProvider =
    NotifierProvider<SessionController, String?>(SessionController.new);

final Provider<GithubApi> apiProvider = Provider<GithubApi>((Ref ref) {
  return GithubApi(
    token: ref.watch(sessionProvider),
    cacheEnabled: ref.watch(settingsProvider).cacheEnabled,
  );
});

/// 通用设置：下载、镜像、起始页、图片加载等。
@immutable
class AppSettings {
  const AppSettings({
    this.startPage = 'home',
    this.useSystemDownloader = true,
    this.useMirror = false,
    this.mirrorBase = 'https://gh-proxy.com/',
    this.disableImages = false,
    this.cacheEnabled = true,
  });

  final String startPage;
  final bool useSystemDownloader;
  final bool useMirror;
  final String mirrorBase;
  final bool disableImages;
  final bool cacheEnabled;

  AppSettings copyWith({
    String? startPage,
    bool? useSystemDownloader,
    bool? useMirror,
    String? mirrorBase,
    bool? disableImages,
    bool? cacheEnabled,
  }) {
    return AppSettings(
      startPage: startPage ?? this.startPage,
      useSystemDownloader: useSystemDownloader ?? this.useSystemDownloader,
      useMirror: useMirror ?? this.useMirror,
      mirrorBase: mirrorBase ?? this.mirrorBase,
      disableImages: disableImages ?? this.disableImages,
      cacheEnabled: cacheEnabled ?? this.cacheEnabled,
    );
  }
}

class AppSettingsController extends Notifier<AppSettings> {
  static const String _kStartPage = 'openhub.start_page';
  static const String _kSystemDownloader = 'openhub.system_downloader';
  static const String _kUseMirror = 'openhub.use_mirror';
  static const String _kMirrorBase = 'openhub.mirror_base';
  static const String _kDisableImages = 'openhub.disable_images';
  static const String _kCache = 'openhub.cache_enabled';

  SharedPreferences get _prefs => ref.read(prefsProvider);

  @override
  AppSettings build() {
    return AppSettings(
      startPage: _prefs.getString(_kStartPage) ?? 'home',
      useSystemDownloader: _prefs.getBool(_kSystemDownloader) ?? true,
      useMirror: _prefs.getBool(_kUseMirror) ?? false,
      mirrorBase: _prefs.getString(_kMirrorBase) ?? 'https://gh-proxy.com/',
      disableImages: _prefs.getBool(_kDisableImages) ?? false,
      cacheEnabled: _prefs.getBool(_kCache) ?? true,
    );
  }

  Future<void> setStartPage(String value) async {
    state = state.copyWith(startPage: value);
    await _prefs.setString(_kStartPage, value);
  }

  Future<void> setSystemDownloader(bool value) async {
    state = state.copyWith(useSystemDownloader: value);
    await _prefs.setBool(_kSystemDownloader, value);
  }

  Future<void> setUseMirror(bool value) async {
    state = state.copyWith(useMirror: value);
    await _prefs.setBool(_kUseMirror, value);
  }

  Future<void> setMirrorBase(String value) async {
    state = state.copyWith(mirrorBase: value);
    await _prefs.setString(_kMirrorBase, value);
  }

  Future<void> setDisableImages(bool value) async {
    state = state.copyWith(disableImages: value);
    await _prefs.setBool(_kDisableImages, value);
  }

  Future<void> setCacheEnabled(bool value) async {
    state = state.copyWith(cacheEnabled: value);
    await _prefs.setBool(_kCache, value);
  }
}

final NotifierProvider<AppSettingsController, AppSettings> settingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
  AppSettingsController.new,
);

/// 镜像地址常量（下载加速）
class MirrorPresets {
  const MirrorPresets._();

  static const Map<String, String> presets = <String, String>{
    'gh-proxy.com': 'https://gh-proxy.com/',
    'ghproxy.net': 'https://ghproxy.net/',
    'ghfast.top': 'https://ghfast.top/',
  };
}

/// 起始页候选项：key → (图标, 中文名, 英文名)
class StartPageOption {
  const StartPageOption(this.key, this.zh, this.en, this.icon);

  final String key;
  final String zh;
  final String en;
  final IconData icon;
}

const List<StartPageOption> startPageOptions = <StartPageOption>[
  StartPageOption('home', '主页', 'Home', Icons.home_rounded),
  StartPageOption('notifications', '通知', 'Notifications', Icons.notifications_none_rounded),
  StartPageOption('my-issues', '问题', 'Issues', Icons.error_outline_rounded),
  StartPageOption('my-repos', '我的版本库', 'My repositories', Icons.folder_outlined),
  StartPageOption('starred', '星标版本库', 'Starred', Icons.star_border_rounded),
  StartPageOption('bookmarks', '书签', 'Bookmarks', Icons.bookmark_border_rounded),
  StartPageOption('search', '搜索', 'Search', Icons.search_rounded),
  StartPageOption('trending', '趋势版本库', 'Trending', Icons.trending_up_rounded),
  StartPageOption('public-events', '全球动态', 'Public activity', Icons.public_rounded),
];

/// 把起始页 key 解析成实际路由；需要登录的项在未登录时回到首页。
String resolveStartRoute(String key, String? login) {
  switch (key) {
    case 'home':
    case '/':
      return '/';
    case 'notifications':
    case '/notifications':
      return '/notifications';
    case 'search':
    case '/search':
      return '/search';
    case 'trending':
    case '/trending':
      return '/trending';
    case 'bookmarks':
      return '/bookmarks';
    case 'public-events':
      return '/public-events';
    case 'my-issues':
      return login == null || login.isEmpty ? '/login' : '/my-issues';
    case 'my-repos':
      return login == null || login.isEmpty ? '/login' : '/repos/$login';
    case 'starred':
      return login == null || login.isEmpty
          ? '/login'
          : '/repos/$login?starred=1';
    default:
      return '/';
  }
}

/// 搜索历史（最多 20 条，去重，最近在前）
class SearchHistoryController extends Notifier<List<String>> {
  static const String _key = 'openhub.search_history';
  static const int _limit = 20;

  SharedPreferences get _prefs => ref.read(prefsProvider);

  @override
  List<String> build() => _prefs.getStringList(_key) ?? const <String>[];

  Future<void> add(String query) async {
    final String value = query.trim();
    if (value.isEmpty) return;
    final List<String> next = <String>[
      value,
      ...state.where((String e) => e != value),
    ].take(_limit).toList(growable: false);
    state = next;
    await _prefs.setStringList(_key, next);
  }

  Future<void> remove(String query) async {
    final List<String> next =
        state.where((String e) => e != query).toList(growable: false);
    state = next;
    await _prefs.setStringList(_key, next);
  }

  Future<void> removeAll(Iterable<String> queries) async {
    final Set<String> drop = queries.toSet();
    final List<String> next =
        state.where((String e) => !drop.contains(e)).toList(growable: false);
    state = next;
    await _prefs.setStringList(_key, next);
  }

  Future<void> clear() async {
    state = const <String>[];
    await _prefs.remove(_key);
  }
}

final NotifierProvider<SearchHistoryController, List<String>>
    searchHistoryProvider =
    NotifierProvider<SearchHistoryController, List<String>>(
  SearchHistoryController.new,
);

/// 界面语言：system / zh / en
class LanguageController extends Notifier<String> {
  static const String _key = 'openhub.language';

  @override
  String build() => ref.read(prefsProvider).getString(_key) ?? 'system';

  Future<void> set(String code) async {
    state = code;
    await ref.read(prefsProvider).setString(_key, code);
  }
}

final NotifierProvider<LanguageController, String> languageProvider =
    NotifierProvider<LanguageController, String>(LanguageController.new);
