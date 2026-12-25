import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/build_info.dart';
import '../../data/models/release.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/section_label.dart';

/// 本项目的公开仓库
const String kRepoUrl = 'https://github.com/hanximeng/OpenHub';

class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final bool zh = Localizations.localeOf(context).languageCode != 'en';

    final List<(IconData, String, String)> features = <(IconData, String, String)>[
      (
        Icons.login_rounded,
        zh ? '内嵌 GitHub 授权' : 'Built-in GitHub sign-in',
        zh ? '支持多账号，账号密码与二次验证都在 GitHub 页面完成'
            : 'Multi-account; sign-in happens on GitHub',
      ),
      (
        Icons.rss_feed_rounded,
        zh ? '动态与全球动态' : 'Feed and public activity',
        zh ? '关注的人与版本库的动作，以及全站公开事件' : 'Events from people and repositories you follow',
      ),
      (
        Icons.folder_open_rounded,
        zh ? '版本库浏览' : 'Repository browsing',
        zh ? '文件、提交与 diff、问题、已发布版本、分支' : 'Files, commits and diffs, issues, releases, branches',
      ),
      (
        Icons.description_outlined,
        zh ? 'Markdown 渲染' : 'Markdown rendering',
        zh ? 'README、问题与评论都能正常阅读，可切换查看源码'
            : 'README, issues and comments render properly, with a source view',
      ),
      (
        Icons.bolt_rounded,
        zh ? '镜像加速下载' : 'Mirror download',
        zh ? '下载发布版本附件、单个文件或整个源码包'
            : 'Download release assets, single files or the whole source archive',
      ),
      (
        Icons.translate_rounded,
        zh ? '多语言' : 'Localization',
        zh ? '中文与英文，可跟随系统' : 'Chinese and English, following the system if you want',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(zh ? '关于' : 'About')),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.pagePadding),
        children: <Widget>[
          AppCard(
            child: Row(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    'assets/images/app_icon.png',
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'OpenHub',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: t.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        BuildInfo.labelFor(zh),
                        style: TextStyle(fontSize: 12, color: t.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.sectionGap),
          SectionLabel(zh ? '说明' : 'About this app'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  zh
                      ? 'OpenHub 是一个开源的 GitHub 客户端，用来在手机上看代码、跟进动态和处理问题。'
                      : 'OpenHub is an open-source GitHub client for reading code, following activity and handling issues on a phone.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.7,
                    color: t.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  zh
                      ? '登录走 GitHub 官方授权，App 不接触也不保存你的密码；所有凭据只留在这台设备上。'
                      : 'Sign-in uses GitHub’s official authorization: the app never sees or stores your password, and credentials stay on this device.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.7,
                    color: t.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.sectionGap),
          SectionLabel(zh ? '功能' : 'Features'),
          AppCardGroup(
            children: <Widget>[
              for (final (IconData icon, String title, String subtitle) in features)
                AppCardItem(
                  leadingIcon: icon,
                  title: title,
                  subtitle: subtitle,
                ),
            ],
          ),
          const SizedBox(height: AppTokens.sectionGap),
          SectionLabel(zh ? '更新' : 'Updates'),
          AppCardGroup(
            children: <Widget>[
              AppCardItem(
                leadingIcon: Icons.info_outline_rounded,
                title: zh ? '当前版本' : 'Current version',
                subtitle: BuildInfo.labelFor(zh),
              ),
              AppCardItem(
                leadingIcon: Icons.system_update_alt_rounded,
                title: zh ? '检查更新' : 'Check for updates',
                subtitle: zh ? '从 GitHub 拉取最新发布版本' : 'Fetch the latest release from GitHub',
                trailing: Icon(Icons.chevron_right_rounded,
                    color: t.textTertiary),
                onTap: () => _checkUpdate(context, ref, zh),
              ),
              AppCardItem(
                leadingIcon: Icons.public_rounded,
                title: zh ? '查看仓库' : 'View repository',
                subtitle: 'hanximeng/OpenHub',
                trailing: Icon(Icons.open_in_new_rounded,
                    size: 18, color: t.textTertiary),
                onTap: () => launchUrl(
                  Uri.parse(kRepoUrl),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.sectionGap),
          SectionLabel(zh ? '开源协议' : 'License'),
          AppCardGroup(
            children: <Widget>[
              const AppCardItem(
                leadingIcon: Icons.gavel_rounded,
                title: 'GPL-3.0',
                subtitle: 'Free software, distributed under the GPL-3.0 license',
              ),
              AppCardItem(
                leadingIcon: Icons.favorite_outline_rounded,
                title: zh ? '创意来源' : 'Credits',
                subtitle: zh
                    ? '早期产品形态参考 ThirtyDegreesRay/OpenHub'
                    : 'Early product shape inspired by ThirtyDegreesRay/OpenHub',
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _checkUpdate(
      BuildContext context, WidgetRef ref, bool zh) async {
    try {
      final Release? latest =
          await ref.read(apiProvider).latestRelease('hanximeng', 'OpenHub');
      if (!context.mounted) return;
      if (latest == null) {
        await showAppDialog<void>(
          context: context,
          title: zh ? '检查更新' : 'Check for updates',
          message: zh
              ? '仓库还没有发布任何正式版本。\n当前版本：${BuildInfo.version}'
              : 'No published release yet.\nCurrent version: ${BuildInfo.version}',
          actions: <AppDialogAction>[
            AppDialogAction(
              label: zh ? '好' : 'OK',
              primary: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
        return;
      }
      final bool newer = _isNewer(latest.tagName, BuildInfo.version);
      await showAppDialog<void>(
        context: context,
        title: newer
            ? (zh ? '发现新版本' : 'Update available')
            : (zh ? '已是最新版本' : 'You are up to date'),
        message: newer
            ? (zh
                ? '当前版本：${BuildInfo.version}\n最新版本：${latest.tagName}\n\n${latest.name}'
                : 'Current: ${BuildInfo.version}\nLatest: ${latest.tagName}\n\n${latest.name}')
            : (zh
                ? '当前版本：${BuildInfo.version}\n最新版本：${latest.tagName}'
                : 'Current: ${BuildInfo.version}\nLatest: ${latest.tagName}'),
        actions: <AppDialogAction>[
          AppDialogAction(
            label: zh ? '关闭' : 'Close',
            onPressed: () => Navigator.of(context).pop(),
          ),
          if (newer)
            AppDialogAction(
              label: zh ? '打开下载' : 'Download',
              primary: true,
              onPressed: () {
                Navigator.of(context).pop();
                final String url = latest.htmlUrl ?? '$kRepoUrl/releases';
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
              },
            ),
        ],
      );
    } catch (error) {
      if (!context.mounted) return;
      await showAppDialog<void>(
        context: context,
        title: zh ? '检查更新失败' : 'Update check failed',
        message: '$error',
        actions: <AppDialogAction>[
          AppDialogAction(
            label: zh ? '好' : 'OK',
            primary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }
  }

  /// 比较 `v1.2.3` 与 `0.0.229` 这类版本号
  static bool _isNewer(String remote, String current) {
    List<int> parse(String value) {
      final String cleaned = value.replaceAll(RegExp(r'^[vV]'), '').split('-').first;
      return cleaned
          .split('.')
          .map((String e) => int.tryParse(e) ?? 0)
          .toList(growable: false);
    }

    final List<int> a = parse(remote);
    final List<int> b = parse(current);
    final int length = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < length; i++) {
      final int left = i < a.length ? a[i] : 0;
      final int right = i < b.length ? b[i] : 0;
      if (left != right) return left > right;
    }
    return false;
  }
}
