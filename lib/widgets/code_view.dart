import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// 轻量语法着色：不引第三方高亮库，只区分关键字 / 字符串 / 数字 / 注释，
/// 颜色全部复用语义令牌（accent / success / warning / textTertiary）。
class CodeHighlighter {
  const CodeHighlighter._();

  static const Map<String, List<String>> _keywords = <String, List<String>>{
    'dart': <String>[
      'class', 'extends', 'implements', 'final', 'const', 'var', 'void',
      'return', 'if', 'else', 'for', 'while', 'switch', 'case', 'import',
      'export', 'await', 'async', 'try', 'catch', 'throw', 'new', 'this',
      'super', 'null', 'true', 'false', 'enum', 'required', 'late', 'static',
    ],
    'java': <String>[
      'class', 'interface', 'extends', 'implements', 'public', 'private',
      'protected', 'static', 'final', 'void', 'return', 'if', 'else', 'for',
      'while', 'switch', 'case', 'import', 'package', 'new', 'this', 'super',
      'null', 'true', 'false', 'try', 'catch', 'throws', 'enum',
    ],
    'kotlin': <String>[
      'class', 'object', 'fun', 'val', 'var', 'private', 'public', 'internal',
      'return', 'if', 'else', 'when', 'for', 'while', 'import', 'package',
      'null', 'true', 'false', 'data', 'sealed', 'suspend',
    ],
    'js': <String>[
      'function', 'const', 'let', 'var', 'return', 'if', 'else', 'for',
      'while', 'class', 'extends', 'import', 'export', 'await', 'async',
      'null', 'true', 'false', 'new', 'this',
    ],
    'python': <String>[
      'def', 'class', 'return', 'if', 'elif', 'else', 'for', 'while', 'import',
      'from', 'as', 'with', 'try', 'except', 'raise', 'None', 'True', 'False',
      'lambda', 'yield', 'async', 'await',
    ],
  };

  static List<String> keywordsFor(String path) {
    final String ext = path.contains('.') ? path.split('.').last.toLowerCase() : '';
    switch (ext) {
      case 'dart':
        return _keywords['dart']!;
      case 'java':
        return _keywords['java']!;
      case 'kt':
      case 'kts':
        return _keywords['kotlin']!;
      case 'js':
      case 'ts':
      case 'jsx':
      case 'tsx':
        return _keywords['js']!;
      case 'py':
        return _keywords['python']!;
      default:
        return const <String>[];
    }
  }

  static String commentPrefixFor(String path) {
    final String ext = path.contains('.') ? path.split('.').last.toLowerCase() : '';
    return const <String>['py', 'sh', 'yaml', 'yml', 'toml'].contains(ext) ? '#' : '//';
  }

  /// 把一行代码切成带颜色的片段。
  static List<InlineSpan> spansFor(
    String line,
    AppTokens t, {
    required List<String> keywords,
    required String commentPrefix,
  }) {
    final List<InlineSpan> spans = <InlineSpan>[];
    final RegExp pattern = RegExp(
      '(${RegExp.escape(commentPrefix)}.*\$)|("(?:[^"\\\\]|\\\\.)*"|\'(?:[^\'\\\\]|\\\\.)*\')|(\\b\\d+(?:\\.\\d+)?\\b)'
      '|(\\b(?:${keywords.isEmpty ? '__none__' : keywords.join('|')})\\b)',
    );
    int index = 0;
    for (final RegExpMatch match in pattern.allMatches(line)) {
      if (match.start > index) {
        spans.add(TextSpan(text: line.substring(index, match.start)));
      }
      final String? comment = match.group(1);
      final String? string = match.group(2);
      final String? number = match.group(3);
      final String? keyword = match.group(4);
      late final Color color;
      if (comment != null) {
        color = t.textTertiary;
      } else if (string != null) {
        color = t.success;
      } else if (number != null) {
        color = t.warning;
      } else {
        color = t.accent;
      }
      spans.add(TextSpan(
        text: match.group(0),
        style: TextStyle(
          color: color,
          fontWeight: keyword != null ? FontWeight.w600 : FontWeight.w400,
        ),
      ));
      index = match.end;
    }
    if (index < line.length) {
      spans.add(TextSpan(text: line.substring(index)));
    }
    return spans;
  }
}
