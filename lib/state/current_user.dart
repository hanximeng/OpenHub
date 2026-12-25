import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/user.dart';
import 'app_state.dart';

/// 当前登录用户：没有 token 时返回 null，不做任何网络请求。
final FutureProvider<GithubUser?> currentUserProvider =
    FutureProvider<GithubUser?>((Ref ref) async {
  final String? token = ref.watch(sessionProvider);
  final api = ref.watch(apiProvider);
  // mock 模式下没有真实 token，也照样拉一次，方便界面走查
  if (api.isMock) return api.me();
  if (token == null || token.isEmpty) return null;
  return api.me();
});
