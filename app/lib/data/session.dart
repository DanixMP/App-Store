import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/api.dart';
import '../core/theme.dart';

final classroomUsername = RegExp(r'^[a-z0-9_.]{3,20}$');

final sessionProvider = AsyncNotifierProvider<SessionController, Account?>(
  SessionController.new,
  retry: (_, _) => null,
);

class Account {
  Account.fromJson(Map<String, dynamic> json, this._token, {Object? sessionKey})
    : id = json['id'] as int,
      classId = json['class_id'] as int?,
      className = json['class_name'] as String?,
      classChoices = {
        for (final item in json['class_choices'] as List<dynamic>? ?? const [])
          item['id'] as int: item['name'] as String,
      },
      isProfessor = json['professor'] as bool,
      isSuperAdmin = json['super_admin'] as bool? ?? false,
      studentId = json['student_id'] as String?,
      _sessionKey = sessionKey ?? Object();

  Account._inClass(Account account, this.classId, this.className)
    : id = account.id,
      classChoices = account.classChoices,
      isProfessor = account.isProfessor,
      isSuperAdmin = account.isSuperAdmin,
      studentId = account.studentId,
      _token = account._token,
      _sessionKey = account._sessionKey;

  final int id;
  final int? classId;
  final String? className;
  final Map<int, String> classChoices;
  final bool isProfessor;
  final bool isSuperAdmin;
  final String? studentId;
  final String? _token;
  final Object _sessionKey;

  bool get isStaff => isProfessor || isSuperAdmin;
}

class SessionController extends AsyncNotifier<Account?> {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'classdrop.session';

  @override
  Future<Account?> build() async {
    final client = ref.watch(apiClientProvider);
    final token = kIsWeb ? null : await _storage.read(key: _tokenKey);
    if (!kIsWeb && token == null) return null;
    try {
      final response = await client.get<Map<String, dynamic>>(
        'me',
        options: _options(token),
      );
      return _restoreClass(Account.fromJson(response.data!, token));
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) rethrow;
      if (!kIsWeb) await _storage.delete(key: _tokenKey);
      return null;
    }
  }

  Future<void> signIn(String username, String password) =>
      _open('auth/login', {'username': username, 'password': password});

  Future<void> register(Map<String, Object?> data) =>
      _open('auth/register', data);

  Future<void> _open(String path, Map<String, Object?> data) async {
    final response = await ref
        .read(apiClientProvider)
        .post<Map<String, dynamic>>(path, data: data);
    final body = response.data!;
    final token = kIsWeb ? null : body['token'] as String;
    if (token != null) await _storage.write(key: _tokenKey, value: token);
    if (ref.mounted)
      state = AsyncData(_restoreClass(Account.fromJson(body, token)));
  }

  Future<void> signOut() async {
    final account = state.value;
    if (account == null) return;
    await request<void>('auth/logout', method: 'POST');
    await _clear(account);
  }

  Future<bool> selectClass(Account viewer, int id) async {
    if (id == viewer.classId) return identical(viewer, state.value);
    final response = await request<Map<String, dynamic>>(
      'me',
      classId: id,
      expectedAccount: viewer,
    );
    return await _updateAccount(viewer, response.data!) != null;
  }

  Future<int?> createClass(Account viewer, String name) async {
    final response = await request<Map<String, dynamic>>(
      'admin/classes',
      method: 'POST',
      data: {'name': name},
      expectedAccount: viewer,
    );
    return (await _updateAccount(viewer, response.data!))?.classId;
  }

  String _classPreference(Account account) =>
      'classdrop.activeClass.${account.id}';

  Account _restoreClass(Account account) {
    if (!account.isStaff) return account;
    final saved = ref
        .read(preferencesProvider)
        .getInt(_classPreference(account));
    final name = account.classChoices[saved];
    return name == null ? account : Account._inClass(account, saved, name);
  }

  Future<Account?> _updateAccount(
    Account previous,
    Map<String, dynamic> data,
  ) async {
    if (!ref.mounted || !identical(previous, state.value)) return null;
    final updated = Account.fromJson(
      data,
      previous._token,
      sessionKey: previous._sessionKey,
    );
    state = AsyncData(updated);
    if (updated.classId case final id?) {
      try {
        await ref
            .read(preferencesProvider)
            .setInt(_classPreference(updated), id);
      } catch (_) {
        // The class is still selected for this launch if storage is unavailable.
      }
    }
    return ref.mounted && identical(updated, state.value) ? updated : null;
  }

  Future<Response<T>> request<T>(
    String path, {
    String method = 'GET',
    Object? data,
    bool uploading = false,
    Account? expectedAccount,
    int? classId,
  }) async {
    final account = state.value;
    if (account == null ||
        (expectedAccount != null && !identical(account, expectedAccount))) {
      throw StateError('A matching session is required');
    }
    final selectedClass = classId ?? account.classId;
    try {
      return await ref
          .read(apiClientProvider)
          .request<T>(
            path,
            data: data,
            queryParameters: selectedClass == null
                ? null
                : {'class_id': selectedClass},
            options: _options(
              account._token,
              method: method,
              uploading: uploading,
            ),
          );
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) await _clear(account);
      rethrow;
    }
  }

  Future<void> _clear(Account account) async {
    if (!ref.mounted ||
        !identical(state.value?._sessionKey, account._sessionKey))
      return;
    // Stop using the revoked token even if the secure storage cannot be updated.
    state = const AsyncData(null);
    if (!kIsWeb) await _storage.delete(key: _tokenKey);
  }

  Options _options(String? token, {String? method, bool uploading = false}) =>
      Options(
        method: method,
        headers: token == null ? null : {'Authorization': 'Bearer $token'},
        sendTimeout: uploading
            ? const Duration(minutes: 5)
            : const Duration(seconds: 15),
        receiveTimeout: uploading ? const Duration(minutes: 2) : null,
        followRedirects: false,
      );
}
