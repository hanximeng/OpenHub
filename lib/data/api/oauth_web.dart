import 'package:dio/dio.dart';

import '../../config/oauth_config.dart';

class OAuthException implements Exception {
  const OAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 授权码换 token（GitHub 授权码模式，必须带 client secret）。
class OAuthWebApi {
  OAuthWebApi({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://github.com/',
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 25),
                headers: <String, dynamic>{'Accept': 'application/json'},
              ),
            );

  final Dio _dio;

  Future<String> exchangeCode(String code) async {
    if (!OAuthConfig.isConfigured) {
      throw const OAuthException('未配置 OAuth client secret，无法完成登录。');
    }
    final Response<dynamic> res = await _dio.post<dynamic>(
      'login/oauth/access_token',
      data: <String, String>{
        'client_id': OAuthConfig.clientId,
        'client_secret': OAuthConfig.clientSecret,
        'code': code,
        'redirect_uri': OAuthConfig.redirectUri,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    final Object? data = res.data;
    if (data is! Map<String, dynamic>) {
      throw const OAuthException('GitHub 返回了无法解析的响应。');
    }
    final String? token = data['access_token'] as String?;
    if (token != null && token.isNotEmpty) return token;
    throw OAuthException(
      '换取 token 失败：${data['error'] ?? ''} ${data['error_description'] ?? ''}'
          .trim(),
    );
  }
}
