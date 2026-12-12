import 'dart:typed_data';

class Artwork {
  const Artwork.memory(this.bytes, this.description) : id = null, url = null;
  const Artwork.remote(this.id, this.url, this.description) : bytes = null;

  final Uint8List? bytes;
  final String? id;
  final Uri? url;
  final String description;
}

class Member {
  const Member({
    required this.id,
    required this.name,
    required this.username,
    this.bio = '',
    this.avatar,
    this.banner,
    this.isProfessor = false,
    this.isSuperAdmin = false,
  });

  final int id;
  final String name;
  final String username;
  final String bio;
  final Artwork? avatar;
  final Artwork? banner;
  final bool isProfessor;
  final bool isSuperAdmin;

  bool get isStaff => isProfessor || isSuperAdmin;
}

class BuildFile {
  const BuildFile.local(this.name, this.bytes, this.openRead)
    : id = null,
      url = null;
  const BuildFile.remote(this.name, this.bytes, this.id, this.url)
    : openRead = null;

  final String name;
  final int bytes;
  final String? id;
  final Uri? url;
  final Stream<List<int>> Function()? openRead;

  String get extension => name.split('.').last.toUpperCase();
}

class Project {
  const Project({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.updatedAt,
    this.icon,
    this.screenshots = const [],
    this.build,
    this.demoFile,
    this.demoLink,
    this.repository,
    this.hidden = false,
  });

  final int id;
  final int ownerId;
  final String title;
  final String description;
  final DateTime updatedAt;
  final Artwork? icon;
  final List<Artwork> screenshots;
  final BuildFile? build;
  final BuildFile? demoFile;
  final Uri? demoLink;
  final Uri? repository;
  final bool hidden;

  Artwork? get preview => screenshots.firstOrNull;

  bool get countsForProgress =>
      !hidden &&
      title.trim().isNotEmpty &&
      description.trim().isNotEmpty &&
      screenshots.isNotEmpty;
}

class ChatMessage {
  const ChatMessage(this.id, this.senderId, this.body, this.sentAt);

  final int id;
  final int senderId;
  final String body;
  final DateTime sentAt;
}

class Contribution {
  const Contribution(this.memberId, this.day);

  final int memberId;
  final DateTime day;
}

// Contribution days use the classroom's Tehran time zone.
DateTime classroomDay([DateTime? instant]) {
  final tehran = (instant ?? DateTime.now()).toUtc().add(
    const Duration(hours: 3, minutes: 30),
  );
  return DateTime.utc(tehran.year, tehran.month, tehran.day);
}

class ProgressRules {
  const ProgressRules({this.requiredApps = 1, this.targetStudents});

  final int requiredApps;
  final int? targetStudents;
}

class Classroom {
  static const empty = Classroom(
    members: [],
    projects: [],
    messages: [],
    contributions: [],
  );

  const Classroom({
    required this.members,
    required this.projects,
    required this.messages,
    required this.contributions,
    this.rules = const ProgressRules(),
  });

  final List<Member> members;
  final List<Project> projects;
  final List<ChatMessage> messages;
  final List<Contribution> contributions;
  final ProgressRules rules;

  Iterable<Project> get published =>
      projects.where((project) => !project.hidden);
  Iterable<Member> get students => members.where((member) => !member.isStaff);
  int get target => rules.targetStudents ?? students.length;
  int get finished => students.where((member) => isFinished(member.id)).length;
  double get completion =>
      target == 0 ? 0 : (finished / target).clamp(0, 1).toDouble();

  Member? member(int? id) =>
      members.where((member) => member.id == id).firstOrNull;
  Project? project(int? id) =>
      projects.where((project) => project.id == id).firstOrNull;

  int validApps(int memberId) => projects.where((project) {
    return project.ownerId == memberId && project.countsForProgress;
  }).length;

  bool isFinished(int memberId) => validApps(memberId) >= rules.requiredApps;

  Map<DateTime, int> activity({int? memberId}) {
    final counts = <DateTime, int>{};
    for (final contribution in contributions) {
      if (memberId == null || contribution.memberId == memberId) {
        counts.update(
          contribution.day,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }
    return counts;
  }

  Classroom withMessages(List<ChatMessage> messages) => Classroom(
    members: members,
    projects: projects,
    messages: messages,
    contributions: contributions,
    rules: rules,
  );
}
