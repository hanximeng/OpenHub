import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../config/oauth_config.dart';
import '../../data/api/oauth_web.dart';
import '../../state/app_state.dart';
import '../../state/accounts.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/empty_state.dart';

/// 内嵌 GitHub 登录页：账号密码与二次验证都在这个 WebView 里完成，
/// App 只在回调地址上截获授权码，再换 token。
class OAuthLoginPage extends ConsumerStatefulWidget {
  const OAuthLoginPage({super.key});

  @override
  ConsumerState<OAuthLoginPage> createState() => _OAuthLoginPageState();
}

class _OAuthLoginPageState extends ConsumerState<OAuthLoginPage> {
  WebViewController? _controller;
  double _progress = 0;
  bool _exchanging = false;
  String? _error;
  String _currentUrl = '';
  int _netRetries = 0;

  /// GitHub 会把 WebView 的默认 UA（带 "; wv"）当成不安全浏览器，
  /// 表现就是登录后又被踢回登录页。这里伪装成常规手机 Chrome。
  static const String _mobileChromeUa =
      'Mozilla/5.0 (Linux; Android 14; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36';

  @override
  void initState() {
    super.initState();
    if (!OAuthConfig.isConfigured) return;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(_mobileChromeUa)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int value) {
            if (mounted) setState(() => _progress = value / 100);
          },
          onUrlChange: (UrlChange change) {
            final String? url = change.url;
            if (url == null) return;
            if (mounted) setState(() => _currentUrl = url);
            _maybeHandleCallback(url);
          },
          onPageStarted: (String url) {
            if (mounted) setState(() => _currentUrl = url);
            _maybeHandleCallback(url);
          },
          onWebResourceError: (WebResourceError error) {
            if (error.isForMainFrame == false) return;
            final String desc = error.description;
            final bool transient = desc.contains('ERR_CONNECTION_RESET') ||
                desc.contains('ERR_TIMED_OUT') ||
                desc.contains('ERR_CONNECTION_CLOSED') ||
                desc.contains('ERR_NAME_NOT_RESOLVED');
            if (transient && _netRetries < 2) {
              _netRetries += 1;
              Future<void>.delayed(const Duration(milliseconds: 1200), () {
                _controller?.reload();
              });
              return;
            }
            if (mounted) setState(() => _error = '加载失败：$desc');
          },
          onNavigationRequest: (NavigationRequest request) {
            if (_isCallback(request.url)) {
              _handleRedirect(request.url);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(OAuthConfig.authorizeUri());
  }

  bool _isCallback(String url) {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null) return false;
    final bool hasCode = uri.queryParameters.containsKey('code');
    final bool hasError = uri.queryParameters.containsKey('error');
    if (!hasCode && !hasError) return false;
    return url.startsWith(OAuthConfig.redirectUri) || uri.host == 'github.com';
  }

  void _maybeHandleCallback(String url) {
    if (_exchanging || _error != null) return;
    if (_isCallback(url)) _handleRedirect(url);
  }

  Future<void> _handleRedirect(String url) async {
    final Uri uri = Uri.parse(url);
    final String? code = uri.queryParameters['code'];
    final String? error = uri.queryParameters['error'];
    final String? description = uri.queryParameters['error_description'];
    if (error != null) {
      setState(() => _error = description ?? error);
      return;
    }
    if (code == null || code.isEmpty) {
      setState(() => _error = '回调里没有授权码。');
      return;
    }
    setState(() => _exchanging = true);
    try {
      final String token = await OAuthWebApi().exchangeCode(code);
      await ref.read(accountsProvider.notifier).add(token);
      await ref.read(sessionProvider.notifier).signIn(token);
      // 补全账号资料（登录名 / 昵称 / 头像）
      try {
        final user = await ref.read(apiProvider).me();
        await ref.read(accountsProvider.notifier).updateProfile(token, user);
      } catch (_) {
        // 网络异常时下次切换账号会自动补全
      }
      if (!mounted) return;
      context.go('/');
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        _exchanging = false;
        _error = '$exception';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    if (!OAuthConfig.isConfigured) {
      return Scaffold(
        appBar: AppBar(title: const Text('登录')),
        body: EmptyState(
          icon: Icons.key_off_rounded,
          title: '缺少 OAuth client secret',
          message: '用 tool/build_apk.ps1 构建（会从 tool/oauth.local.env 注入），'
              '或加 --dart-define=GITHUB_CLIENT_SECRET=xxx 重新构建。',
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(_exchanging ? '正在登录…' : 'GitHub 登录'),
        actions: <Widget>[
          IconButton(
            tooltip: '回到首页',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => context.go('/'),
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          WebViewWidget(controller: _controller!),
          if (_progress < 1)
            LinearProgressIndicator(
              value: _progress == 0 ? null : _progress,
              color: t.accent,
              backgroundColor: t.accentSoft,
            ),
          if (_exchanging)
            ColoredBox(
              color: t.background.withValues(alpha: 0.92),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    CircularProgressIndicator(color: t.accent),
                    const SizedBox(height: 14),
                    Text(
                      '正在用授权码换取 token…',
                      style: TextStyle(fontSize: 13, color: t.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          if (_error != null)
            ColoredBox(
              color: t.background,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.error_outline_rounded,
                          color: t.danger, size: 28),
                      const SizedBox(height: 10),
                      Text(
                        '登录失败',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: t.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 13, height: 1.6, color: t.textSecondary),
                      ),
                      const SizedBox(height: 16),
                      AppButton(
                        label: '重新登录',
                        onPressed: () {
                          setState(() => _error = null);
                          _controller?.loadRequest(OAuthConfig.authorizeUri());
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (kDebugMode && _currentUrl.isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: t.textPrimary.withValues(alpha: 0.86),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: SelectableText(
                  _currentUrl,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 10,
                    height: 1.3,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
