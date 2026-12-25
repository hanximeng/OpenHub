import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../config/build_info.dart';
import '../../services/mirror_speed_test.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/section_label.dart';
import '../../widgets/app_dialog.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppearanceState appearance = ref.watch(appearanceProvider);
    final AppSettings settings = ref.watch(settingsProvider);
    final bool zh = Localizations.localeOf(context).languageCode != 'en';
    final AppTokens t = context.tokens;

    return Scaffold(
      appBar: AppBar(title: Text(zh ? '设置' : 'Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.pagePadding),
        children: <Widget>[
          SectionLabel(zh ? '外观' : 'Appearance'),
          AppCardGroup(
            children: <Widget>[
              for (final ThemeMode mode in <ThemeMode>[
                ThemeMode.system,
                ThemeMode.light,
                ThemeMode.dark,
              ])
                AppCardItem(
                  leadingIcon: switch (mode) {
                    ThemeMode.system => Icons.brightness_auto_rounded,
                    ThemeMode.light => Icons.light_mode_rounded,
                    ThemeMode.dark => Icons.dark_mode_rounded,
                  },
                  title: switch (mode) {
                    ThemeMode.system => zh ? '跟随系统' : 'System',
                    ThemeMode.light => zh ? '浅色' : 'Light',
                    ThemeMode.dark => zh ? '深色' : 'Dark',
                  },
                  trailing: appearance.mode == mode
                      ? Icon(Icons.check_rounded, color: t.accent)
                      : null,
                  onTap: () =>
                      ref.read(appearanceProvider.notifier).setMode(mode),
                ),
            ],
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  zh ? '主题强调色' : 'Accent color',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: t.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  zh ? '只用于主操作与选中态' : 'Primary actions and selection only',
                  style: TextStyle(fontSize: 12, color: t.textSecondary),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final AccentPreset preset in AccentPresets.list)
                      AppChip(
                        label: zh ? preset.zh : preset.en,
                        selected: appearance.accent.toARGB32() ==
                            preset.color.toARGB32(),
                        leading: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: preset.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        onTap: () => ref
                            .read(appearanceProvider.notifier)
                            .setAccent(preset.color),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // ---------- 启动 ----------
          const SizedBox(height: AppTokens.sectionGap),
          SectionLabel(zh ? '启动' : 'Startup',
              hint: zh ? '下次打开生效' : 'Applies on next launch'),
          AppCardGroup(
            children: <Widget>[
              AppCardItem(
                leadingIcon: Icons.rocket_launch_outlined,
                title: zh ? '起始页面' : 'Start page',
                subtitle: _startLabel(settings.startPage, zh),
                trailing:
                    Icon(Icons.chevron_right_rounded, color: t.textTertiary),
                onTap: () => _pickStartPage(context, ref, settings.startPage, zh),
              ),
            ],
          ),

          // ---------- 下载与加速 ----------
          const SizedBox(height: AppTokens.sectionGap),
          SectionLabel(zh ? '下载与加速' : 'Downloads'),
          AppCardGroup(
            children: <Widget>[
              AppCardItem(
                leadingIcon: Icons.download_rounded,
                title: zh ? '使用系统默认下载器' : 'Use system downloader',
                subtitle: zh
                    ? '通知栏显示进度，保存到 Download 目录'
                    : 'Progress in notification, saved to Download',
                trailing: Switch(
                  value: settings.useSystemDownloader,
                  activeThumbColor: t.accent,
                  onChanged: (bool value) => ref
                      .read(settingsProvider.notifier)
                      .setSystemDownloader(value),
                ),
              ),
              AppCardItem(
                leadingIcon: Icons.bolt_rounded,
                title: zh ? '镜像加速下载' : 'Mirror acceleration',
                subtitle: settings.useMirror
                    ? settings.mirrorBase
                    : (zh ? '国内直连慢时开启' : 'Enable when GitHub is slow'),
                trailing: Switch(
                  value: settings.useMirror,
                  activeThumbColor: t.accent,
                  onChanged: (bool value) => ref
                      .read(settingsProvider.notifier)
                      .setUseMirror(value),
                ),
              ),
            ],
          ),
          if (settings.useMirror) ...<Widget>[
            const SizedBox(height: 12),
            _MirrorPicker(
              current: settings.mirrorBase,
              zh: zh,
              onPick: (String value) =>
                  ref.read(settingsProvider.notifier).setMirrorBase(value),
            ),
          ],

          // ---------- 网络与缓存 ----------
          const SizedBox(height: AppTokens.sectionGap),
          SectionLabel(zh ? '网络与缓存' : 'Network & cache'),
          AppCardGroup(
            children: <Widget>[
              AppCardItem(
                leadingIcon: Icons.image_not_supported_outlined,
                title: zh ? '禁用网络图片' : 'Disable network images',
                subtitle: zh
                    ? '省流量：头像与 README 图片显示为占位'
                    : 'Save data: avatars and README images show placeholders',
                trailing: Switch(
                  value: settings.disableImages,
                  activeThumbColor: t.accent,
                  onChanged: (bool value) => ref
                      .read(settingsProvider.notifier)
                      .setDisableImages(value),
                ),
              ),
              AppCardItem(
                leadingIcon: Icons.cached_rounded,
                title: zh ? '缓存控制' : 'Cache',
                subtitle: zh
                    ? '3 分钟内复用相同请求的结果'
                    : 'Reuse identical requests for 3 minutes',
                trailing: Switch(
                  value: settings.cacheEnabled,
                  activeThumbColor: t.accent,
                  onChanged: (bool value) => ref
                      .read(settingsProvider.notifier)
                      .setCacheEnabled(value),
                ),
              ),
              AppCardItem(
                leadingIcon: Icons.cleaning_services_outlined,
                title: zh ? '清除缓存' : 'Clear cache',
                subtitle: zh ? '立即丢弃已缓存的接口结果' : 'Discard cached responses now',
                trailing: Icon(Icons.chevron_right_rounded,
                    color: t.textTertiary),
                onTap: () {
                  ref.read(apiProvider).clearCache();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(zh ? '缓存已清除' : 'Cache cleared')),
                  );
                },
              ),
              AppCardItem(
                leadingIcon: Icons.translate_rounded,
                title: zh ? '语言' : 'Language',
                subtitle: _languageLabel(ref.watch(languageProvider), zh),
                trailing: Icon(Icons.chevron_right_rounded,
                    color: t.textTertiary),
                onTap: () => _pickLanguage(context, ref, zh),
              ),
            ],
          ),

          // ---------- 账号 ----------
          const SizedBox(height: AppTokens.sectionGap),
          SectionLabel(zh ? '账号' : 'Accounts'),
          AppCardGroup(
            children: <Widget>[
              AppCardItem(
                leadingIcon: Icons.manage_accounts_outlined,
                title: zh ? '账号管理' : 'Accounts',
                subtitle: zh
                    ? '多账号切换 / 添加 / 退出登录'
                    : 'Switch, add, sign out',
                trailing:
                    Icon(Icons.chevron_right_rounded, color: t.textTertiary),
                onTap: () => context.push('/accounts'),
              ),
            ],
          ),

          // ---------- 关于 ----------
          const SizedBox(height: AppTokens.sectionGap),
          SectionLabel(zh ? '关于' : 'About'),
          AppCardGroup(
            children: <Widget>[
              AppCardItem(
                leadingIcon: Icons.info_outline_rounded,
                title: 'OpenHub',
                subtitle: BuildInfo.labelFor(zh),
              ),
              AppCardItem(
                leadingIcon: Icons.gavel_rounded,
                title: zh ? '开源协议' : 'License',
                subtitle: 'GPL-3.0',
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  static String _startLabel(String key, bool zh) {
    for (final StartPageOption option in startPageOptions) {
      if (option.key == key) return zh ? option.zh : option.en;
    }
    return key;
  }
}

/// 镜像站选择 + 测速（不提供手填输入框）
class _MirrorPicker extends StatefulWidget {
  const _MirrorPicker({
    required this.current,
    required this.zh,
    required this.onPick,
  });

  final String current;
  final bool zh;
  final ValueChanged<String> onPick;

  @override
  State<_MirrorPicker> createState() => _MirrorPickerState();
}

class _MirrorPickerState extends State<_MirrorPicker> {
  final Map<String, int?> _results = <String, int?>{};
  bool _testing = false;

  Future<void> _runTest() async {
    setState(() {
      _testing = true;
      _results.clear();
    });
    for (final MapEntry<String, String> entry in MirrorPresets.presets.entries) {
      final int? ms = await MirrorSpeedTest.ping(entry.value);
      if (!mounted) return;
      setState(() => _results[entry.key] = ms);
    }
    if (mounted) setState(() => _testing = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final bool zh = widget.zh;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                zh ? '镜像站' : 'Mirror',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: t.textPrimary,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _testing ? null : _runTest,
                icon: _testing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.speed_rounded, size: 16),
                label: Text(zh ? '测速' : 'Test'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final MapEntry<String, String> entry
                  in MirrorPresets.presets.entries)
                AppChip(
                  label: _results.containsKey(entry.key)
                      ? '${entry.key} · ${_results[entry.key] == null ? (zh ? '超时' : 'timeout') : '${_results[entry.key]}ms'}'
                      : entry.key,
                  selected: widget.current == entry.value,
                  onTap: () => widget.onPick(entry.value),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            zh
                ? '开启后，Release 附件下载会走所选镜像：镜像前缀 + 原链接。'
                : 'Release downloads go through the selected mirror.',
            style: TextStyle(fontSize: 11, height: 1.5, color: t.textTertiary),
          ),
        ],
      ),
    );
  }
}

String _languageLabel(String code, bool zh) => switch (code) {
      'zh' => '简体中文',
      'en' => 'English',
      _ => zh ? '跟随系统' : 'System',
    };

/// 起始页面：弹窗卡片选择（图标 + 名称，不显示路径）
Future<void> _pickStartPage(
  BuildContext context,
  WidgetRef ref,
  String current,
  bool zh,
) async {
  final AppTokens t = context.tokens;
  final String? picked = await showAppDialog<String>(
    context: context,
    title: zh ? '起始页面' : 'Start page',
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final StartPageOption option in startPageOptions)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(option.icon,
                  size: 20,
                  color:
                      current == option.key ? t.accent : t.textSecondary),
              title: Text(
                zh ? option.zh : option.en,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: current == option.key
                      ? FontWeight.w600
                      : FontWeight.w400,
                  color: t.textPrimary,
                ),
              ),
              trailing: current == option.key
                  ? Icon(Icons.check_rounded, color: t.accent)
                  : null,
              onTap: () => Navigator.of(context).pop(option.key),
            ),
        ],
      ),
    ),
    actions: <AppDialogAction>[
      AppDialogAction(
        label: zh ? '取消' : 'Cancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );
  if (picked != null) {
    await ref.read(settingsProvider.notifier).setStartPage(picked);
  }
}

Future<void> _pickLanguage(
  BuildContext context,
  WidgetRef ref,
  bool zh,
) async {
  final String current = ref.read(languageProvider);
  final AppTokens t = context.tokens;
  final Map<String, String> options = <String, String>{
    'system': zh ? '跟随系统' : 'System',
    'zh': '简体中文',
    'en': 'English',
  };
  final String? picked = await showAppDialog<String>(
    context: context,
    title: zh ? '语言' : 'Language',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final MapEntry<String, String> entry in options.entries)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(
              entry.value,
              style: TextStyle(fontSize: 15, color: t.textPrimary),
            ),
            trailing: current == entry.key
                ? Icon(Icons.check_rounded, color: t.accent)
                : null,
            onTap: () => Navigator.of(context).pop(entry.key),
          ),
      ],
    ),
    actions: <AppDialogAction>[
      AppDialogAction(
        label: zh ? '取消' : 'Cancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );
  if (picked != null) {
    await ref.read(languageProvider.notifier).set(picked);
  }
}
