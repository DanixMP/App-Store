import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api.dart';
import 'classroom.dart';
import 'models.dart';
import 'session.dart';

final adminOverviewProvider = FutureProvider.autoDispose
    .family<AdminOverview, Account>((ref, viewer) async {
      final response = await ref
          .read(sessionProvider.notifier)
          .request<Map<String, dynamic>>(
            'admin/overview',
            expectedAccount: viewer,
          );
      return AdminOverview.fromJson(response.data!);
    }, retry: (_, _) => null);

final adminProjectProvider = FutureProvider.autoDispose
    .family<({Project project, String author, int classId}), (Account, int)>((
      ref,
      key,
    ) async {
      final (viewer, id) = key;
      final base = Uri.parse(ref.watch(apiBaseUrlProvider));
      final response = await ref
          .read(sessionProvider.notifier)
          .request<Map<String, dynamic>>(
            'admin/apps/$id',
            expectedAccount: viewer,
          );
      final data = response.data!;
      return (
        project: projectFromJson(data['project'] as Map<String, dynamic>, base),
        author: data['author'] as String,
        classId: data['classroom_id'] as int,
      );
    }, retry: (_, _) => null);

class AdminOverview {
  AdminOverview.fromJson(Map<String, dynamic> data)
    : classes = {
        for (final row in data['classes'] as List<dynamic>)
          row['id'] as int: row['name'] as String,
      },
      accounts = [
        for (final row in data['accounts'] as List<dynamic>)
          AdminAccount.fromJson(row as Map<String, dynamic>),
      ];

  final Map<int, String> classes;
  final List<AdminAccount> accounts;
}

class AdminAccount {
  AdminAccount.fromJson(Map<String, dynamic> data)
    : id = data['id'] as int,
      classIds = (data['classroom_ids'] as List<dynamic>).cast<int>(),
      name = data['name'] as String,
      username = data['username'] as String,
      studentId = data['student_id'] as String?,
      isActive = data['active'] as bool,
      isProfessor = data['professor'] as bool,
      isSuperAdmin = data['super_admin'] as bool,
      createdAt = data['created_at'] == null
          ? null
          : _date(data['created_at'] as int),
      createdVia = data['created_via'] as String?,
      createdBy = data['created_by'] as String?,
      uploads = [
        for (final row in data['uploads'] as List<dynamic>)
          AdminUpload.fromJson(row as Map<String, dynamic>),
      ];

  final int id;
  final List<int> classIds;
  final String name;
  final String username;
  final String? studentId;
  final bool isActive;
  final bool isProfessor;
  final bool isSuperAdmin;
  final DateTime? createdAt;
  final String? createdVia;
  final String? createdBy;
  final List<AdminUpload> uploads;

  bool get isStudent => !isProfessor && !isSuperAdmin;
}

class AdminUpload {
  AdminUpload.fromJson(Map<String, dynamic> data)
    : id = data['id'] as int,
      classId = data['classroom_id'] as int,
      title = data['title'] as String,
      hidden = data['hidden'] as bool,
      updatedAt = _date(data['updated_at'] as int);

  final int id;
  final int classId;
  final String title;
  final bool hidden;
  final DateTime updatedAt;
}

DateTime _date(int seconds) =>
    DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
