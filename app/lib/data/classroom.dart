import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api.dart';
import 'models.dart';
import 'session.dart';

final classroomStoreProvider = AsyncNotifierProvider<ClassroomStore, Classroom>(
  ClassroomStore.new,
  retry: (_, _) => null,
);

final classroomProvider = Provider<Classroom>((ref) {
  return ref.watch(classroomStoreProvider).value ?? Classroom.empty;
});

final currentMemberProvider = Provider<Member?>((ref) {
  final id = ref.watch(sessionProvider.select((session) => session.value?.id));
  return ref.watch(classroomProvider).member(id);
});

class ClassroomStore extends AsyncNotifier<Classroom> {
  var _uploads = Expando<String>();
  int _snapshotVersion = 0;
  int _chatVersion = 0;
  bool _refreshing = false;
  bool _polling = false;

  Account? get _account => ref.read(sessionProvider).value;
  SessionController get _session => ref.read(sessionProvider.notifier);

  @override
  Future<Classroom> build() async {
    final account = ref.watch(sessionProvider).value;
    _uploads = Expando<String>();
    _snapshotVersion++;
    _chatVersion++;
    if (account == null) return Classroom.empty;
    final base = Uri.parse(ref.watch(apiBaseUrlProvider));
    final response = await _session.request<Map<String, dynamic>>(
      'classroom',
      expectedAccount: account,
    );
    return _classroom(response.data!, base);
  }

  Future<void> refresh() async {
    final account = _account;
    if (account == null || state.isLoading || _refreshing) return;
    final version = _snapshotVersion;
    final chatVersion = _chatVersion;
    _refreshing = true;
    try {
      final response = await _session.request<Map<String, dynamic>>(
        'classroom',
        expectedAccount: account,
      );
      if (_isCurrent(account) && _snapshotVersion == version) {
        _apply(response.data!, keepChat: _chatVersion != chatVersion);
      }
    } on DioException {
      // Keep the last visible classroom when a background refresh fails.
    } finally {
      _refreshing = false;
    }
  }

  Future<int> saveProject({
    required int? id,
    required String publicationKey,
    required String title,
    required String description,
    required Artwork? icon,
    required List<Artwork> screenshots,
    required BuildFile? build,
    required BuildFile? demoFile,
    required Uri? demoLink,
    required Uri? repository,
  }) async {
    final account = _account!;
    final data = {
      if (id == null) 'publication_key': publicationKey,
      'title': title.trim(),
      'description': description.trim(),
      'icon': await _artwork(account, icon, 'icon'),
      'screenshots': [
        for (final image in screenshots)
          await _artwork(account, image, 'screenshot'),
      ],
      'package': await _file(account, build, 'package'),
      'video': await _file(account, demoFile, 'video'),
      'video_link': demoLink?.toString(),
      'repository': repository?.toString(),
    };
    final response = await _write(
      account,
      id == null ? 'apps' : 'apps/$id',
      id == null ? 'POST' : 'PATCH',
      data,
    );
    if (_isCurrent(account)) {
      _apply(response['classroom'] as Map<String, dynamic>, keepChat: true);
    }
    return response['id'] as int;
  }

  Future<void> deleteProject(int id, {int? classId}) =>
      _change('apps/$id', 'DELETE', classId: classId);

  Future<void> setProjectHidden(int id, bool hidden, {int? classId}) => _change(
    'apps/$id/hide',
    'PATCH',
    data: {'hidden': hidden},
    classId: classId,
  );

  Future<void> updateProfile({
    required String bio,
    required Artwork? avatar,
    required Artwork? banner,
  }) async {
    final account = _account!;
    final data = {
      'bio': bio.trim(),
      'avatar': await _artwork(account, avatar, 'avatar'),
      'banner': await _artwork(account, banner, 'banner'),
    };
    final response = await _write(account, 'me', 'PATCH', data);
    if (_isCurrent(account)) _apply(response, keepChat: true);
  }

  Future<void> updateRules(ProgressRules rules) => _change(
    'classes/${_account!.classId}/settings',
    'PATCH',
    data: {
      'required_apps': rules.requiredApps,
      'target_students': rules.targetStudents,
    },
  );

  Future<void> _change(
    String path,
    String method, {
    Object? data,
    int? classId,
  }) async {
    final account = _account!;
    final response = await _write(
      account,
      path,
      method,
      data,
      classId: classId,
    );
    if (_isCurrent(account) &&
        (classId == null || classId == account.classId)) {
      _apply(response, keepChat: true);
    }
  }

  Future<Map<String, dynamic>> _write(
    Account account,
    String path,
    String method,
    Object? data, {
    int? classId,
  }) async {
    try {
      final response = await _session.request<Map<String, dynamic>>(
        path,
        method: method,
        data: data,
        expectedAccount: account,
        classId: classId,
      );
      return response.data!;
    } on DioException catch (error) {
      if (_isCurrent(account) &&
          apiErrorCode(error) == 'attachment_unavailable') {
        _uploads = Expando<String>();
      }
      rethrow;
    }
  }

  Future<void> refreshChat() async {
    if (_account?.classId == null || _polling) return;
    _polling = true;
    try {
      await _chat('chat/messages', 'GET');
    } on DioException {
      // The next poll retries without interrupting the current conversation.
    } finally {
      _polling = false;
    }
  }

  Future<void> sendMessage(String body) =>
      _chat('chat/messages', 'POST', {'body': body});

  Future<void> deleteMessage(ChatMessage message) =>
      _chat('chat/messages/${message.id}', 'DELETE');

  Future<void> _chat(String path, String method, [Object? data]) async {
    final account = _account;
    if (account == null) return;
    final version = _chatVersion;
    final response = await _session.request<List<dynamic>>(
      path,
      method: method,
      data: data,
      expectedAccount: account,
    );
    if (!_isCurrent(account) || (method == 'GET' && version != _chatVersion)) {
      return;
    }
    final classroom = state.value;
    if (classroom == null) return;
    _chatVersion++;
    final messages = _unpack(response.data!, _message);
    if (messages.length == classroom.messages.length &&
        messages.indexed.every(
          (item) => item.$2.id == classroom.messages[item.$1].id,
        )) {
      return;
    }
    state = AsyncData(classroom.withMessages(messages));
    if (messages.any((message) => classroom.member(message.senderId) == null)) {
      await refresh();
    }
  }

  bool _isCurrent(Account account) =>
      ref.mounted && identical(account, _account);

  void _apply(Map<String, dynamic> data, {required bool keepChat}) {
    _snapshotVersion++;
    final previous = state.value?.messages;
    final updated = _classroom(data, Uri.parse(ref.read(apiBaseUrlProvider)));
    if (!keepChat) _chatVersion++;
    state = AsyncData(
      keepChat && previous != null ? updated.withMessages(previous) : updated,
    );
  }

  Future<String?> _artwork(Account account, Artwork? image, String kind) async {
    if (image == null) return null;
    return image.id ??
        await _stage(
          account,
          image,
          kind,
          () => MultipartFile.fromBytes(
            image.bytes!,
            filename: image.description,
          ),
        );
  }

  Future<String?> _file(Account account, BuildFile? file, String kind) async {
    if (file == null) return null;
    return file.id ??
        await _stage(
          account,
          file,
          kind,
          () => MultipartFile.fromStream(
            file.openRead!,
            file.bytes,
            filename: file.name,
          ),
        );
  }

  Future<String> _stage(
    Account account,
    Object attachment,
    String kind,
    MultipartFile Function() file,
  ) async {
    if (!_isCurrent(account)) throw StateError('Session changed');
    final saved = _uploads[attachment];
    if (saved != null) return saved;
    final response = await _session.request<Map<String, dynamic>>(
      'uploads',
      method: 'POST',
      expectedAccount: account,
      uploading: true,
      data: FormData.fromMap({'kind': kind, 'file': file()}),
    );
    final id = response.data!['id'] as String;
    if (_isCurrent(account)) _uploads[attachment] = id;
    return id;
  }
}

List<T> _unpack<T>(Object? raw, T Function(Map<String, dynamic>) read) => [
  for (final item in raw as List<dynamic>) read(item as Map<String, dynamic>),
];

DateTime _instant(Object? seconds) =>
    DateTime.fromMillisecondsSinceEpoch((seconds as int) * 1000, isUtc: true);

ChatMessage _message(Map<String, dynamic> data) => ChatMessage(
  data['id'] as int,
  data['sender_id'] as int,
  data['body'] as String,
  _instant(data['sent_at']),
);

Artwork _image(Map<String, dynamic> file, Uri base) => Artwork.remote(
  file['id'] as String,
  base.resolve(file['url'] as String),
  file['name'] as String,
);

Artwork? _optionalImage(Object? file, Uri base) =>
    file == null ? null : _image(file as Map<String, dynamic>, base);

Project projectFromJson(Map<String, dynamic> project, Uri base) {
  Uri? link(Object? url) => url == null ? null : Uri.parse(url as String);
  BuildFile? attachment(Map<String, dynamic>? file) => file == null
      ? null
      : BuildFile.remote(
          file['name'] as String,
          file['size'] as int,
          file['id'] as String,
          base.resolve(file['url'] as String),
        );
  return Project(
    id: project['id'] as int,
    ownerId: project['owner_id'] as int,
    title: project['title'] as String,
    description: project['description'] as String,
    updatedAt: _instant(project['updated_at']),
    hidden: project['hidden'] as bool,
    icon: _optionalImage(project['icon'], base),
    screenshots: _unpack(project['screenshots'], (file) => _image(file, base)),
    build: attachment(project['package'] as Map<String, dynamic>?),
    demoFile: attachment(project['video'] as Map<String, dynamic>?),
    demoLink: link(project['video_link']),
    repository: link(project['repository']),
  );
}

Classroom _classroom(Map<String, dynamic> data, Uri base) {
  final rules = data['rules'] as Map<String, dynamic>;
  return Classroom(
    members: _unpack(
      data['members'],
      (member) => Member(
        id: member['id'] as int,
        name: member['name'] as String,
        username: member['username'] as String,
        bio: member['bio'] as String,
        isProfessor: member['professor'] as bool,
        isSuperAdmin: member['super_admin'] as bool? ?? false,
        avatar: _optionalImage(member['avatar'], base),
        banner: _optionalImage(member['banner'], base),
      ),
    ),
    projects: _unpack(
      data['projects'],
      (project) => projectFromJson(project, base),
    ),
    messages: _unpack(data['messages'], _message),
    contributions: _unpack(
      data['contributions'],
      (event) => Contribution(
        event['member_id'] as int,
        DateTime.parse('${event['day']}T00:00:00Z'),
      ),
    ),
    rules: ProgressRules(
      requiredApps: rules['required_apps'] as int,
      targetStudents: rules['target_students'] as int?,
    ),
  );
}
