import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/user.dart';
import 'app_state.dart';
import 'current_user.dart';

/// 本地保存的账号（token 即凭据，只存本机）
class AppAccount {
  const AppAccount({
    required this.token,
    this.login = '',
    this.name,
    this.avatarUrl,
  });

  final String token;
  final String login;
  final String? name;
  final String? avatarUrl;

  String get displayName =>
      (name != null && name!.trim().isNotEmpty) ? name! : login;

  AppAccount copyWith({String? login, String? name, String? avatarUrl}) =>
      AppAccount(
        token: token,
        login: login ?? this.login,
        name: name ?? this.name,
        avatarUrl: avatarUrl ?? this.avatarUrl,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'token': token,
        'login': login,
        if (name != null) 'name': name,
        if (avatarUrl != null) 'avatarUrl': avatarUrl,
      };

  factory AppAccount.fromJson(Map<String, dynamic> json) => AppAccount(
        token: '${json['token'] ?? ''}',
        login: '${json['login'] ?? ''}',
        name: json['name'] as String?,
        avatarUrl: json['avatarUrl'] as String?,
      );
}

class AppAccounts {
  const AppAccounts({this.items = const <AppAccount>[]});

  final List<AppAccount> items;

  bool contains(String token) => items.any((AppAccount a) => a.token == token);
}

class AccountsController extends Notifier<AppAccounts> {
  static const String _key = 'openhub.accounts';

  SharedPreferences get _prefs => ref.read(prefsProvider);

  @override
  AppAccounts build() {
    final String? raw = _prefs.getString(_key);
    final List<AppAccount> items = <AppAccount>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is List) {
          items.addAll(decoded
              .whereType<Map<String, dynamic>>()
              .map(AppAccount.fromJson)
              .where((AppAccount a) => a.token.isNotEmpty));
        }
      } on FormatException {
        // 忽略损坏数据
      }
    }
    // 兼容旧版单 token 登录
    final String? legacy = _prefs.getString('openhub.token');
    if (items.isEmpty && legacy != null && legacy.isNotEmpty) {
      items.add(AppAccount(token: legacy));
    }
    return AppAccounts(items: items);
  }

  Future<void> _persist(List<AppAccount> items) async {
    state = AppAccounts(items: items);
    await _prefs.setString(
      _key,
      jsonEncode(items.map((AppAccount a) => a.toJson()).toList()),
    );
  }

  /// 新增（已存在则忽略）
  Future<void> add(String token) async {
    if (token.isEmpty || state.contains(token)) return;
    await _persist(<AppAccount>[AppAccount(token: token), ...state.items]);
  }

  /// 登录后补全账号资料
  Future<void> updateProfile(String token, GithubUser user) async {
    final List<AppAccount> next = state.items
        .map((AppAccount a) => a.token == token
            ? a.copyWith(
                login: user.login,
                name: user.name,
                avatarUrl: user.avatarUrl,
              )
            : a)
        .toList(growable: false);
    await _persist(next);
  }

  Future<void> remove(String token) async {
    await _persist(
        state.items.where((AppAccount a) => a.token != token).toList(growable: false));
  }

  Future<void> clear() async {
    await _persist(const <AppAccount>[]);
    await _prefs.remove('openhub.token');
  }

  Future<void> switchTo(AppAccount account) async {
    await ref.read(sessionProvider.notifier).signIn(account.token);
    ref.invalidate(currentUserProvider);
    // 资料缺失时补一次
    if (account.login.isEmpty) {
      try {
        final GithubUser user = await ref.read(apiProvider).me();
        await updateProfile(account.token, user);
      } catch (_) {
        // 网络问题忽略，下次切换再补
      }
    }
  }
}

final NotifierProvider<AccountsController, AppAccounts> accountsProvider =
    NotifierProvider<AccountsController, AppAccounts>(AccountsController.new);
