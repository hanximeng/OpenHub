import 'package:html/parser.dart' as html_parser;

/// GitHub Trending 网页上的一条仓库。
class TrendingRepo {
  const TrendingRepo({
    required this.owner,
    required this.name,
    this.description,
    this.language,
    this.stars,
    this.starsToday,
    this.forks,
  });

  final String owner;
  final String name;
  final String? description;
  final String? language;
  final String? stars;
  final String? starsToday;
  final String? forks;

  String get fullName => '$owner/$name';
}

/// 解析 github.com/trending 的列表结构（对结构变化尽量宽容）。
List<TrendingRepo> parseTrendingHtml(String source) {
  if (source.trim().isEmpty) return const <TrendingRepo>[];
  final document = html_parser.parse(source);
  final List<TrendingRepo> repos = <TrendingRepo>[];
  for (final article in document.querySelectorAll('article.Box-row')) {
    final titleLink = article.querySelector('h2 a');
    final href = titleLink?.attributes['href'] ?? '';
    final String full = href.startsWith('/') ? href.substring(1) : href;
    if (!full.contains('/')) continue;
    final List<String> parts = full.split('/');
    final String? description = article
        .querySelector('p')
        ?.text
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final String? language = article
        .querySelector('[itemprop="programmingLanguage"]')
        ?.text
        .trim();
    String? stars;
    String? forks;
    for (final link in article.querySelectorAll('a.Link--muted')) {
      final String text = link.text.replaceAll(',', '').trim();
      if (link.attributes['href']?.endsWith('/stargazers') ?? false) {
        stars = text;
      } else if (link.attributes['href']?.endsWith('/forks') ?? false) {
        forks = text;
      }
    }
    final String starsToday = article
            .querySelector('span.d-inline-block.float-sm-right')
            ?.text
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim() ??
        '';
    repos.add(
      TrendingRepo(
        owner: parts.first,
        name: parts.last,
        description: (description?.isEmpty ?? true) ? null : description,
        language: (language?.isEmpty ?? true) ? null : language,
        stars: stars,
        forks: forks,
        starsToday: starsToday.isEmpty ? null : starsToday,
      ),
    );
  }
  return repos;
}
