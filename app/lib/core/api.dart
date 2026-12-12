import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_adapter.dart' if (dart.library.js_interop) 'api_adapter_web.dart';
import 'localization.dart';

final apiBaseUrlProvider = Provider<String>((ref) {
  const configured = String.fromEnvironment('API_BASE_URL');
  if (configured.isNotEmpty) {
    return configured.replaceFirst(RegExp(r'/+$'), '');
  }
  if (kIsWeb) {
    final origin = Uri.base;
    if (origin.port == 3000 &&
        ['localhost', '127.0.0.1'].contains(origin.host)) {
      return '${origin.scheme}://${origin.host}:8000/api/v1';
    }
    return '${origin.origin}/api/v1';
  }
  final host = defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : '127.0.0.1';
  return 'http://$host:8000/api/v1';
});

final apiClientProvider = Provider<Dio>((ref) {
  final client = Dio(
    BaseOptions(
      baseUrl: '${ref.watch(apiBaseUrlProvider)}/',
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  configureAdapter(client);
  ref.onDispose(() => client.close(force: true));
  return client;
});

String? apiErrorCode(Object error) {
  if (error is! DioException) return null;
  final data = error.response?.data;
  if (data is! Map) return null;
  final detail = data['detail'];
  return detail is String ? detail : null;
}

String apiErrorMessage(BuildContext context, Object error) {
  final l = context.l10n;
  return switch (apiErrorCode(error)) {
    'invalid_credentials' => l.invalidCredentials,
    'username_taken' => l.usernameTaken,
    'student_id_taken' => l.studentIdTaken,
    'class_unavailable' => l.classUnavailable,
    'class_name_taken' => l.classNameTaken,
    'class_required' => l.adminClassRequired,
    'too_many_attempts' => l.tooManyAttempts,
    'signed_out' => l.signedOut,
    'invalid_fields' || 'student_target_invalid' => l.invalidFields,
    'permission_denied' => l.permissionDenied,
    'build_unavailable' => l.buildUnavailable,
    'message_unavailable' => l.messageUnavailable,
    'invalid_attachment' => l.invalidAttachment,
    'attachment_unavailable' => l.attachmentUnavailable,
    'attachment_quota' => l.attachmentQuota,
    _ when error is DioException && error.response == null =>
      l.connectionFailed,
    _ => l.operationFailed,
  };
}
