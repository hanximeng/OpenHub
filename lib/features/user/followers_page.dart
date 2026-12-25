import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/user.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/app_avatar.dart';

class FollowArgs {
  const FollowArgs(this.login, this.followers);

  final String login;
  final bool followers;

  @override
  bool operator ==(Object other) =>
      other is FollowArgs &&
      other.login == login &&
      other.followers == followers;

  @override
  int get hashCode => Object.hash(login, followers);
}

final followProvider = FutureProvider.family<List<GithubUser>, FollowArgs>(
  (Ref ref, FollowArgs args) {
    final api = ref.watch(apiProvider);
    return args.followers
        ? api.followers(args.login)
        : api.following(args.login);
  },
);

class FollowersPage extends ConsumerWidget {
  const FollowersPage({super.key, required this.args});

  final FollowArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    return Scaffold(
      appBar: AppBar(
        title: Text(args.followers
            ? '${args.login} 的粉丝'
            : '${args.login} 关注的人'),
      ),
      body: ref.watch(followProvider(args)).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object error, StackTrace stack) => EmptyState(
              icon: Icons.people_outline_rounded,
              title: '加载失败',
              message: '$error',
            ),
            data: (List<GithubUser> users) {
              if (users.isEmpty) {
                return const EmptyState(
                  icon: Icons.people_outline_rounded,
                  title: '列表为空',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(AppTokens.pagePadding),
                itemCount: users.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (BuildContext context, int index) {
                  final GithubUser user = users[index];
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
                              fontWeight: FontWeight.w600,
                              color: t.textPrimary,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: t.textTertiary),
                      ],
                    ),
                  );
                },
              );
            },
          ),
    );
  }
}
