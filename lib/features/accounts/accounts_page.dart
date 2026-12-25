import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/accounts.dart';
import '../../state/app_state.dart';
import '../../state/current_user.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/section_label.dart';
import '../../widgets/app_dialog.dart';

/// 账号管理：切换 / 删除 / 添加 / 退出
class AccountsPage extends ConsumerWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AppAccounts accounts = ref.watch(accountsProvider);
    final String? current = ref.watch(sessionProvider);
    // 旧版单 token 迁移过来的账号没有资料，进页面时补一次
    final AppAccount? currentAccount = accounts.items
        .cast<AppAccount?>()
        .firstWhere((AppAccount? a) => a?.token == current, orElse: () => null);
    if (currentAccount != null && currentAccount.login.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          final user = await ref.read(apiProvider).me();
          await ref
              .read(accountsProvider.notifier)
              .updateProfile(currentAccount.token, user);
        } catch (_) {
          // 忽略
        }
      });
    }

    return Scaffold(
      appBar: AppBar(title: const Text('账号')),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.pagePadding),
        children: <Widget>[
          const SectionLabel('已登录账号', hint: '点击切换'),
          if (accounts.items.isEmpty)
            const AppCard(
              child: Text(
                '还没有登录任何账号。',
                style: TextStyle(fontSize: 13, color: Color(0xFF757575)),
              ),
            )
          else
            AppCardGroup(
              children: <Widget>[
                for (final AppAccount account in accounts.items)
                  AppCardItem(
                    leading: AppAvatar(
                      url: account.avatarUrl,
                      login: account.login,
                      size: 34,
                    ),
                    title: account.login.isEmpty ? '未知账号' : account.displayName,
                    subtitle: account.login.isEmpty
                        ? '资料待同步（切换到该账号后自动补全）'
                        : '@${account.login}',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (account.token == current)
                          const AppBadge(label: '当前')
                        else
                          Icon(Icons.swap_horiz_rounded,
                              size: 18, color: t.textTertiary),
                        IconButton(
                          tooltip: '移除',
                          icon: Icon(Icons.delete_outline_rounded,
                              size: 18, color: t.textTertiary),
                          onPressed: () => _remove(context, ref, account,
                              isCurrent: account.token == current),
                        ),
                      ],
                    ),
                    onTap: account.token == current
                        ? null
                        : () async {
                            await ref
                                .read(accountsProvider.notifier)
                                .switchTo(account);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    '已切换到 ${account.login.isEmpty ? '该账号' : account.login}'),
                              ),
                            );
                          },
                  ),
              ],
            ),
          const SizedBox(height: 12),
          AppButton(
            label: '添加账号',
            kind: AppButtonKind.secondary,
            expand: true,
            icon: Icons.person_add_alt_1_rounded,
            onPressed: () => context.push('/login'),
          ),
          if (accounts.items.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppTokens.sectionGap),
            const SectionLabel('会话'),
            AppButton(
              label: '退出登录',
              kind: AppButtonKind.danger,
              expand: true,
              icon: Icons.logout_rounded,
              onPressed: () => _signOut(context, ref, current),
            ),
            const SizedBox(height: 8),
            Text(
              '退出只会移除当前账号的登录态，其他已添加的账号仍保留。',
              style: TextStyle(fontSize: 12, height: 1.6, color: t.textSecondary),
            ),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    AppAccount account, {
    required bool isCurrent,
  }) async {
    final bool ok = await showAppConfirm(
      context: context,
      title: '移除账号',
      message: isCurrent
          ? '这是当前账号，移除后会退出登录。'
          : '将从本机移除 ${account.login}，不会影响 GitHub 上的任何内容。',
      confirmLabel: '移除',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(accountsProvider.notifier).remove(account.token);
    if (isCurrent) {
      await ref.read(sessionProvider.notifier).signOut();
      ref.invalidate(currentUserProvider);
      if (context.mounted) context.go('/');
    }
  }

  Future<void> _signOut(
      BuildContext context, WidgetRef ref, String? current) async {
    if (current != null) {
      await ref.read(accountsProvider.notifier).remove(current);
    }
    await ref.read(sessionProvider.notifier).signOut();
    ref.invalidate(currentUserProvider);
    if (context.mounted) context.go('/');
  }
}
