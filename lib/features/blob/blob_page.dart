import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../widgets/markdown_view.dart';

import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/code_view.dart';
import '../../widgets/empty_state.dart';
import '../../services/download_service.dart';
import '../../state/app_state.dart' show settingsProvider;

class BlobArgs {
  const BlobArgs(this.owner, this.name, this.path);

  final String owner;
  final String name;
  final String path;

  @override
  bool operator ==(Object other) =>
      other is BlobArgs &&
      other.owner == owner &&
      other.name == name &&
      other.path == path;

  @override
  int get hashCode => Object.hash(owner, name, path);
}

final blobProvider = FutureProvider.family<String, BlobArgs>(
    (Ref ref, BlobArgs args) =>
        ref.watch(apiProvider).fileContent(args.owner, args.name, args.path));

/// 文件内容查看：等宽字体 + 行号，零阴影白卡。
class BlobPage extends ConsumerStatefulWidget {
  const BlobPage({super.key, required this.args});

  final BlobArgs args;

  @override
  ConsumerState<BlobPage> createState() => _BlobPageState();
}

class _BlobPageState extends ConsumerState<BlobPage> {
  bool _wrap = false;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final AsyncValue<String> content = ref.watch(blobProvider(widget.args));
    final String fileName =
        widget.args.path.contains('/')
            ? widget.args.path.split('/').last
            : widget.args.path;
    return Scaffold(
      appBar: AppBar(
        title: Text(fileName),
        actions: <Widget>[
          IconButton(
            tooltip: '下载文件',
            icon: const Icon(Icons.file_download_outlined),
            onPressed: () async {
              final AppSettings settings = ref.read(settingsProvider);
              final String fileName = widget.args.path.contains('/')
                  ? widget.args.path.split('/').last
                  : widget.args.path;
              final String? url = await ref
                  .read(apiProvider)
                  .fileDownloadUrl(widget.args.owner, widget.args.name, widget.args.path);
              if (!context.mounted) return;
              if (url == null || url.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('这个文件不支持下载')),
                );
                return;
              }
              final String message = await DownloadService.enqueue(
                url: url,
                fileName: fileName,
                mirrorBase: settings.useMirror ? settings.mirrorBase : null,
                useSystemDownloader: settings.useSystemDownloader,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(message)));
            },
          ),
          IconButton(
            tooltip: _wrap ? '不换行' : '自动换行',
            icon: Icon(_wrap ? Icons.wrap_text_rounded : Icons.notes_rounded),
            onPressed: () => setState(() => _wrap = !_wrap),
          ),
          IconButton(
            tooltip: '复制内容',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () async {
              final String text = content.asData?.value ?? '';
              if (text.isEmpty) return;
              await Clipboard.setData(ClipboardData(text: text));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('已复制到剪贴板')),
                );
              }
            },
          ),
        ],
      ),
      body: content.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.description_outlined,
          title: '文件加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(blobProvider(widget.args)),
        ),
        data: (String text) {
          if (text.isEmpty) {
            return const EmptyState(
              icon: Icons.description_outlined,
              title: '这个文件是空的',
              message: '二进制文件或超过 1MB 的文件不提供在线预览。',
            );
          }
          final List<String> lines = text.split('\n');
          final bool isMarkdown = widget.args.path.toLowerCase().endsWith('.md');
          if (isMarkdown) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppTokens.pagePadding),
              child: AppCard(
                child: MarkdownView(
                  data: text,
                  repoFullName: '${widget.args.owner}/${widget.args.name}',
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppTokens.pagePadding),
            itemCount: 1,
            itemBuilder: (BuildContext context, int index) => AppCard(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (int i = 0; i < lines.length; i++)
                      _CodeLine(
                        number: i + 1,
                        text: lines[i],
                        wrap: _wrap,
                        color: t.textPrimary,
                        mutedColor: t.textTertiary,
                        spans: CodeHighlighter.spansFor(
                          lines[i],
                          t,
                          keywords: CodeHighlighter.keywordsFor(widget.args.path),
                          commentPrefix:
                              CodeHighlighter.commentPrefixFor(widget.args.path),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CodeLine extends StatelessWidget {
  const _CodeLine({
    required this.number,
    required this.text,
    required this.wrap,
    required this.color,
    required this.mutedColor,
    required this.spans,
  });

  final int number;
  final String text;
  final bool wrap;
  final Color color;
  final Color mutedColor;
  final List<InlineSpan> spans;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 44,
          child: Text(
            '$number',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              height: 1.6,
              color: mutedColor,
            ),
          ),
        ),
        const SizedBox(width: 12),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: wrap
                ? MediaQuery.sizeOf(context).width - 100
                : double.infinity,
          ),
          child: SelectableText.rich(
            TextSpan(
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12.5,
                height: 1.6,
                color: color,
              ),
              children: text.isEmpty
                  ? <InlineSpan>[const TextSpan(text: ' ')]
                  : spans,
            ),
          ),
        ),
        const SizedBox(width: 16),
      ],
    );
  }
}
