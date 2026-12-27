import 'package:chopper/chopper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

/// Firebase認証トークンを自動的にAPIリクエストに含めるInterceptor
class FirebaseAuthInterceptor implements Interceptor {
  static final _logger = Logger();

  @override
  Future<Response<BodyType>> intercept<BodyType>(Chain<BodyType> chain) async {
    var request = chain.request;

    try {
      // Firebase認証の現在のユーザーを取得
      final user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        // Firebase IDトークンを取得
        final token = await user.getIdToken();

        // AuthorizationヘッダーにBearerトークンを追加
        request = request.copyWith(
          headers: {...request.headers, 'Authorization': 'Bearer $token'},
        );

        if (kDebugMode) {
          _logger.d('Firebase Auth Interceptor: Token added to request');
        }
      } else {
        if (kDebugMode) {
          _logger.d(
            'Firebase Auth Interceptor: No authenticated user, proceeding without token',
          );
        }
      }
    } on Exception catch (e) {
      if (kDebugMode) {
        _logger.e('Firebase Auth Interceptor: Error getting token: $e');
      }
      // エラーが発生した場合はトークンなしで続行
    }
    // 通信エラーを認証エラーと取り違えて再送しない。
    return await chain.proceed(request);
  }
}
