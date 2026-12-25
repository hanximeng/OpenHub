import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

/// 把 README/Issue 里混写的 HTML 转成等价的 Markdown。
///
/// 用 DOM 树遍历而不是正则，因此 `<div><a><img></a></div>`、`<picture>`、表格等
/// 嵌套结构都能正确转换；代码块与行内代码先抽出来，避免其中的 `<` 被当成标签。
class HtmlToMarkdown {
  const HtmlToMarkdown._();

  static String convert(String source) {
    final List<String> blocks = <String>[];
    String text = source;

    // 1. 抽出围栏代码块
    text = text.replaceAllMapped(
      RegExp(r'```[^\n]*\n[\s\S]*?```'),
      (Match m) {
        blocks.add(m[0] ?? '');
        return '\u0000B${blocks.length - 1}\u0000';
      },
    );
    // 2. 抽出行内代码
    text = text.replaceAllMapped(
      RegExp(r'`[^`\n]+`'),
      (Match m) {
        blocks.add(m[0] ?? '');
        return '\u0000B${blocks.length - 1}\u0000';
      },
    );

    String markdown;
    try {
      final dom.DocumentFragment fragment = html_parser.parseFragment(text);
      final StringBuffer out = StringBuffer();
      for (final dom.Node child in fragment.nodes) {
        out.write(_node(child));
      }
      markdown = out.toString();
    } catch (_) {
      markdown = text;
    }

    // 3. 还原
    markdown = markdown.replaceAllMapped(
      RegExp('\u0000B(\\d+)\u0000'),
      (Match m) {
        final int index = int.tryParse(m[1] ?? '') ?? -1;
        return index >= 0 && index < blocks.length ? blocks[index] : '';
      },
    );

    // 压缩多余空行
    markdown = markdown.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return markdown.trim();
  }

  static String _node(dom.Node node) {
    if (node is dom.Text) {
      return node.text.replaceAll(RegExp(r'[ \t]+'), ' ');
    }
    if (node is! dom.Element) return '';

    final String tag = node.localName ?? '';
    final String inner = _children(node);

    switch (tag) {
      case 'br':
        return '\n';
      case 'hr':
        return '\n\n---\n\n';
      case 'a':
        final String href = node.attributes['href'] ?? '';
        // 链接文字不能跨行，否则 Markdown 解析失败（会显示成字面量）
        final String flat = inner.trim().replaceAll(RegExp(r'\s+'), ' ');
        final String label = flat.isEmpty ? href : flat;
        if (href.isEmpty) return label;
        return '[$label]($href)';
      case 'img':
        final String src = node.attributes['src'] ?? '';
        if (src.isEmpty) return '';
        final String alt = node.attributes['alt'] ?? '';
        return '\n![$alt]($src)\n';
      case 'b':
      case 'strong':
        final String text = inner.trim();
        return text.isEmpty ? '' : '**$text**';
      case 'i':
      case 'em':
        final String text = inner.trim();
        return text.isEmpty ? '' : '*$text*';
      case 'del':
      case 's':
        final String text = inner.trim();
        return text.isEmpty ? '' : '~~$text~~';
      case 'code':
        final String text = node.text.trim();
        return text.isEmpty ? '' : '`$text`';
      case 'pre':
        final String text = node.text.trimRight();
        return '\n```\n$text\n```\n';
      case 'h1':
        return '\n# ${inner.trim()}\n\n';
      case 'h2':
        return '\n## ${inner.trim()}\n\n';
      case 'h3':
        return '\n### ${inner.trim()}\n\n';
      case 'h4':
        return '\n#### ${inner.trim()}\n\n';
      case 'h5':
        return '\n##### ${inner.trim()}\n\n';
      case 'h6':
        return '\n###### ${inner.trim()}\n\n';
      case 'p':
        final String text = inner.trim();
        return text.isEmpty ? '' : '\n$text\n';
      case 'blockquote':
        final List<String> lines = inner.trim().split('\n');
        return '\n${lines.map((String l) => '> $l').join('\n')}\n';
      case 'ul':
      case 'ol':
        final StringBuffer buffer = StringBuffer('\n');
        int index = 1;
        for (final dom.Element li
            in node.children.where((dom.Element e) => e.localName == 'li')) {
          final String text = _children(li).trim().replaceAll('\n', ' ');
          buffer.writeln(tag == 'ol' ? '$index. $text' : '- $text');
          index++;
        }
        buffer.write('\n');
        return buffer.toString();
      case 'table':
        return _table(node);
      case 'details':
      case 'summary':
        return inner;
      case 'picture':
        return inner;
      default:
        // div/span/center/font/section 等容器：保留内容
        final String text = inner;
        return text;
    }
  }

  static String _children(dom.Element element) {
    final StringBuffer buffer = StringBuffer();
    for (final dom.Node child in element.nodes) {
      buffer.write(_node(child));
    }
    return buffer.toString();
  }

  static String _table(dom.Element table) {
    final List<List<String>> rows = <List<String>>[];
    for (final dom.Element tr in table.querySelectorAll('tr')) {
      final List<String> cells = tr.children
          .where((dom.Element e) => e.localName == 'td' || e.localName == 'th')
          .map((dom.Element e) => _children(e).trim().replaceAll('\n', ' '))
          .toList();
      if (cells.isNotEmpty) rows.add(cells);
    }
    if (rows.isEmpty) return '';
    final int columns = rows.first.length;
    final StringBuffer buffer = StringBuffer('\n');
    buffer.writeln('| ${rows.first.join(' | ')} |');
    buffer.writeln('| ${List<String>.filled(columns, '---').join(' | ')} |');
    for (final List<String> row in rows.skip(1)) {
      buffer.writeln('| ${row.join(' | ')} |');
    }
    buffer.write('\n');
    return buffer.toString();
  }
}
