import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/api/github_api.dart';
import '../../data/models/event.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/empty_state.dart';

final FutureProvider<List<GithubEvent>> newsFeedProvider =
    FutureProvider<List<GithubEvent>>((Ref ref) async {
  final GithubApi api = ref.watch(apiProvider);
  final String? token = ref.watch(sessionProvider);
  // mock 模式用固定账号走查；真实模式下未登录就不发请求，避免首屏直接报错。
  if (api.isMock) return api.receivedEvents('hanximeng');
  if (token == null || token.isEmpty) return const <GithubEvent>[];
  final String login = (await api.me()).login;
  return api.receivedEvents(login);
});

class NewsPage extends ConsumerWidget {
  const NewsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<GithubEvent>> feed = ref.watch(newsFeedProvider);
    return feed.when(
      loading: () => const SkeletonList(),
      error: (Object error, StackTrace stack) => EmptyState(
        icon: Icons.cloud_off_rounded,
        title: '加载失败',
        message: '请检查网络；如果还没登录，先登录再试。',
        actionLabel: '重试',
        onAction: () => ref.invalidate(newsFeedProvider),
      ),
      data: (List<GithubEvent> events) {
        if (events.isEmpty) {
          final bool loggedIn =
              (ref.watch(sessionProvider) ?? '').isNotEmpty;
          return EmptyState(
            icon: loggedIn
                ? Icons.inbox_outlined
                : Icons.login_rounded,
            title: loggedIn ? '还没有动态' : '还没登录',
            message: loggedIn
                ? '关注一些人和仓库后，这里会出现他们的动作。'
                : '用 GitHub 账号登录后，这里会显示你关注的人与仓库的动态。',
            actionLabel: loggedIn ? '刷新' : '去登录',
            onAction: loggedIn
                ? () => ref.invalidate(newsFeedProvider)
                : () => context.push('/login'),
          );
        }
        return RefreshIndicator(
          color: context.tokens.accent,
          onRefresh: () async => ref.invalidate(newsFeedProvider),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(
                AppTokens.pagePadding, 8, AppTokens.pagePadding, 32),
            itemCount: events.length,
            itemBuilder: (BuildContext context, int index) =>
                EventCard(event: events[index]),
          ),
        );
      },
    );
  }
}

class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event});

  final GithubEvent event;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final List<String> repoParts = event.repoName.split('/');
    final String owner = repoParts.isNotEmpty ? repoParts.first : '';
    final String repo = repoParts.length > 1 ? repoParts[1] : '';

    void openRepo() {
      if (owner.isEmpty || repo.isEmpty) return;
      context.push('/repo/$owner/$repo');
    }

    void openActor() {
      if (event.actor.login.isEmpty) return;
      context.push('/user/${event.actor.login}');
    }

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: openRepo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              GestureDetector(
                onTap: openActor,
                child: AppAvatar(
                  url: event.actor.avatarUrl,
                  login: event.actor.login,
                  size: 40,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: openActor,
                  child: Text(
                    event.actor.login,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: t.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatTimeAgo(event.createdAt),
                style: TextStyle(fontSize: 11, color: t.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            event.actionText,
            style: TextStyle(
              fontSize: 16,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: t.textPrimary,
            ),
          ),
          if (event.detailText != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              event.detailText!,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                height: 1.55,
                color: t.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
