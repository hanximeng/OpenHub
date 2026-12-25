import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';

/// 登录入口：只保留内嵌 GitHub 登录页这一种方式。
class LoginPage extends ConsumerWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    return Scaffold(
      appBar: AppBar(title: const Text('登录')),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.pagePadding),
        children: <Widget>[
          const SizedBox(height: AppTokens.space4),
          Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '登录 OpenHub',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '使用 GitHub 账号授权',
                      style: TextStyle(fontSize: 12, color: t.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.sectionGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '点下面的按钮会打开 GitHub 的登录页，账号密码和双重验证都在页面上完成，'
                  'App 只接收授权结果，不保存密码。',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.7,
                    color: t.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: '打开 GitHub 登录页',
                  expand: true,
                  icon: Icons.login_rounded,
                  onPressed: () => context.push('/login/oauth'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => context.go('/'),
              child: const Text('先随便逛逛'),
            ),
          ),
        ],
      ),
    );
  }
}
