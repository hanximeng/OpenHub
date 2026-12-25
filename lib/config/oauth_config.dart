/// GitHub OAuth App 配置。
///
/// client id 是公开标识；client secret 不能进仓库，用构建参数注入：
///   flutter build apk --dart-define=GITHUB_CLIENT_SECRET=xxxx
/// 或直接跑 tool/build_apk.ps1（会从 tool/oauth.local.env 读取）。
class OAuthConfig {
  const OAuthConfig._();

  static const String clientId = String.fromEnvironment(
    'GITHUB_CLIENT_ID',
    defaultValue: 'Ov23lifoWpNWO3LpnBZ3',
  );

  static const String clientSecret = String.fromEnvironment(
    'GITHUB_CLIENT_SECRET',
    defaultValue: '',
  );

  /// 必须与 OAuth App 里登记的 Redirect URI 完全一致。
  /// 登录页用 WebView 拦截这个地址，不会真的去访问它。
  static const String redirectUri = 'https://github.com/hanximeng';

  static const String scope = 'repo user notifications';

  static bool get isConfigured => clientSecret.isNotEmpty;

  static Uri authorizeUri({String state = 'openhub'}) {
    return Uri.https('github.com', '/login/oauth/authorize', <String, String>{
      'client_id': clientId,
      'redirect_uri': redirectUri,
      'scope': scope,
      'state': state,
    });
  }
}
