import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:url_launcher/url_launcher.dart';

import '../state/app_state.dart';
import '../theme/app_tokens.dart';
import '../util/html_to_markdown.dart';

/// GitHub 风格 Markdown：先把混写的 HTML 用 DOM 树转成 Markdown，
/// 再统一交给 flutter_markdown 渲染，因此标准语法与 HTML 走同一条路径。
class MarkdownView extends ConsumerStatefulWidget {
  const MarkdownView({
    super.key,
    required this.data,
    this.padding = EdgeInsets.zero,
    this.selectable = false,
    this.showSourceToggle = true,
    this.repoFullName,
    this.branch = 'HEAD',
  });

  final String data;
  final EdgeInsetsGeometry padding;
  final bool selectable;
  final bool showSourceToggle;

  /// 形如 `owner/repo`，用于解析相对图片与相对链接
  final String? repoFullName;
  final String branch;

  @override
  ConsumerState<MarkdownView> createState() => _MarkdownViewState();
}

class _MarkdownViewState extends ConsumerState<MarkdownView> {
  bool _source = false;
  late String _markdown = HtmlToMarkdown.convert(widget.data);

  String get _rawBase => widget.repoFullName == null
      ? ''
      : 'https://raw.githubusercontent.com/${widget.repoFullName}/${widget.branch}/';

  @override
  void didUpdateWidget(covariant MarkdownView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _markdown = HtmlToMarkdown.convert(widget.data);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final bool noImages = ref.watch(settingsProvider).disableImages;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.showSourceToggle)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() => _source = !_source),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 28),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(
                _source ? Icons.visibility_outlined : Icons.code_rounded,
                size: 14,
              ),
              label: Text(_source ? '预览' : '源码',
                  style: const TextStyle(fontSize: 12)),
            ),
          ),
        Padding(
          padding: widget.padding,
          child: _source ? _sourceView(t) : _markdownView(t, noImages),
        ),
      ],
    );
  }

  Widget _sourceView(AppTokens t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.fieldFill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SelectableText(
          widget.data,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 12,
            height: 1.55,
            color: t.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _markdownView(AppTokens t, bool noImages) {
    final TextStyle base =
        TextStyle(fontSize: 14, height: 1.7, color: t.textPrimary);
    return MarkdownBody(
      data: _markdown,
      selectable: widget.selectable,
      extensionSet: md.ExtensionSet.gitHubWeb,
      styleSheet: MarkdownStyleSheet(
        p: base,
        a: TextStyle(
          color: t.accent,
          decoration: TextDecoration.underline,
          decorationColor: t.accent.withValues(alpha: 0.4),
        ),
        h1: base.copyWith(fontSize: 22, fontWeight: FontWeight.w700, height: 1.4),
        h1Padding: const EdgeInsets.only(top: 6, bottom: 6),
        h2: base.copyWith(fontSize: 18, fontWeight: FontWeight.w700, height: 1.4),
        h2Padding: const EdgeInsets.only(top: 14, bottom: 6),
        h3: base.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
        h3Padding: const EdgeInsets.only(top: 12, bottom: 4),
        h4: base.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
        h5: base.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        h6: base.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
        strong: base.copyWith(fontWeight: FontWeight.w700),
        em: base.copyWith(fontStyle: FontStyle.italic),
        del: base.copyWith(decoration: TextDecoration.lineThrough),
        blockquote:
            TextStyle(fontSize: 13.5, height: 1.7, color: t.textSecondary),
        blockquoteDecoration: BoxDecoration(
          color: t.fieldFill,
          border: Border(left: BorderSide(color: t.cardBorder, width: 3)),
          borderRadius: BorderRadius.circular(6),
        ),
        blockquotePadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        listBullet: base,
        listIndent: 20,
        listBulletPadding: const EdgeInsets.only(right: 6),
        code: TextStyle(
          fontFamily: 'monospace',
          fontSize: 12.5,
          height: 1.5,
          color: t.textPrimary,
          backgroundColor: t.fieldFill,
        ),
        codeblockDecoration: BoxDecoration(
          color: t.fieldFill,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: t.cardBorder, width: t.borderWidth),
        ),
        codeblockPadding: const EdgeInsets.all(12),
        horizontalRuleDecoration: BoxDecoration(
          border: Border(
              top: BorderSide(color: t.cardBorder, width: t.borderWidth)),
        ),
        tableHead: base.copyWith(fontWeight: FontWeight.w600),
        tableBody: base.copyWith(fontSize: 13),
        tableBorder: TableBorder.all(color: t.cardBorder, width: t.borderWidth),
        tableCellsPadding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        checkbox: TextStyle(fontSize: 13, color: t.textSecondary),
        blockSpacing: 10,
      ),
      imageBuilder: (Uri uri, String? title, String? alt) {
        if (noImages) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              '［已禁用网络图片］${alt ?? uri.toString()}',
              style: TextStyle(fontSize: 12, color: t.textTertiary),
            ),
          );
        }
        final Uri resolved = _resolve(uri);
        // shields.io 支持 .png，避免它的 SVG 里内嵌 base64 图像 + textLength 渲染错位
        final Uri? raster = _rasterVariant(resolved);
        if (raster != null) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Image.network(
              raster.toString(),
              height: 20,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Text(
                alt ?? raster.toString(),
                style: TextStyle(fontSize: 12, color: t.textTertiary),
              ),
            ),
          );
        }
        if (_isSvg(resolved)) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: SvgPicture.network(
              resolved.toString(),
              height: 22,
              fit: BoxFit.contain,
              placeholderBuilder: (_) => SizedBox(
                height: 22,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.image_outlined, size: 14, color: t.textTertiary),
                    const SizedBox(width: 6),
                    Text(
                      alt ?? resolved.toString(),
                      style: TextStyle(fontSize: 12, color: t.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              resolved.toString(),
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: t.fieldFill,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.image_not_supported_outlined,
                        size: 16, color: t.textTertiary),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        alt ?? resolved.toString(),
                        style: TextStyle(fontSize: 12, color: t.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      onTapLink: (String text, String? href, String title) {
        if (href == null || href.isEmpty) return;
        final Uri? parsed = Uri.tryParse(href);
        if (parsed == null) return;
        if (!parsed.hasScheme && widget.repoFullName != null) {
          String path = parsed.path;
          while (path.startsWith('/')) {
            path = path.substring(1);
          }
          if (path.isEmpty) return;
          GoRouter.of(context).push(
            '/blob/${widget.repoFullName}?path=${Uri.encodeComponent(path)}',
          );
          return;
        }
        final Uri uri = _resolve(parsed);
        if (_openInApp(context, uri)) return;
        launchUrl(uri, mode: LaunchMode.externalApplication);
      },
    );
  }

  Uri _resolve(Uri uri) {
    if (uri.hasScheme && uri.host.isNotEmpty) return uri;
    if (_rawBase.isEmpty) return uri;
    String path = uri.path;
    while (path.startsWith('/') || path.startsWith('./')) {
      path = path.startsWith('/') ? path.substring(1) : path.substring(2);
    }
    return Uri.parse('$_rawBase$path');
  }

  static bool _isSvg(Uri uri) {
    final String path = uri.path.toLowerCase();
    if (path.endsWith('.svg')) return true;
    if (uri.host.endsWith('badgen.net')) return true;
    return false;
  }

  static Uri? _rasterVariant(Uri uri) {
    if (uri.host != 'img.shields.io') return null;
    if (uri.path.endsWith('.png') || uri.path.endsWith('.jpg')) return null;
    return uri.replace(path: '${uri.path}.png');
  }

  /// github.com 链接优先在 App 内处理，处理不了才交给浏览器
  static bool _openInApp(BuildContext context, Uri uri) {
    final String host = uri.host.toLowerCase();
    if (host != 'github.com' && host != 'www.github.com') return false;
    final List<String> seg =
        uri.pathSegments.where((String s) => s.isNotEmpty).toList();
    if (seg.isEmpty) return false;
    final GoRouter router = GoRouter.of(context);
    if (seg.length == 1) {
      router.push('/user/${seg[0]}');
      return true;
    }
    final String owner = seg[0];
    final String repo = seg[1];
    if (seg.length == 2) {
      router.push('/repo/$owner/$repo');
      return true;
    }
    switch (seg[2]) {
      case 'issues':
        if (seg.length >= 4) {
          router.push('/issue/$owner/$repo/${seg[3]}');
          return true;
        }
      case 'commit':
        if (seg.length >= 4) {
          router.push('/repo/$owner/$repo/commit/${seg[3]}');
          return true;
        }
      case 'releases':
        if (seg.length >= 5 && seg[3] == 'tag') {
          final String tag = Uri.encodeComponent(seg.sublist(4).join('/'));
          router.push('/repo/$owner/$repo/releases/$tag');
          return true;
        }
      case 'blob':
        if (seg.length >= 5) {
          final String path = Uri.encodeComponent(seg.sublist(4).join('/'));
          router.push('/blob/$owner/$repo?path=$path');
          return true;
        }
      case 'tree':
        if (seg.length >= 5) {
          final String path = Uri.encodeComponent(seg.sublist(4).join('/'));
          router.push('/repo/$owner/$repo/files?path=$path');
          return true;
        }
    }
    router.push('/repo/$owner/$repo');
    return true;
  }
}
