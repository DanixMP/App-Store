import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/localization.dart';
import '../../data/classroom.dart';
import '../../data/models.dart';
import '../../widgets/contribution_heatmap.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';
import '../../widgets/project_widgets.dart';
import 'progress_card.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classroom = ref.watch(classroomProvider);
    final l = context.l10n;
    final member = ref.watch(currentMemberProvider);
    final published = classroom.published;
    final buildCount = published
        .where((project) => project.build != null)
        .length;
    final screenshots = published.fold(
      0,
      (total, project) => total + project.screenshots.length,
    );
    return Scaffold(
      appBar: AppBar(
        leading: const RouteBackButton('/home'),
        title: Text(l.progress),
      ),
      body: PageList(
        maxWidth: 744,
        children: [
          PageHeading(l.classProgress, l.publishingMilestone),
          const SizedBox(height: 18),
          ProgressCard(classroom: classroom, member: member),
          const SizedBox(height: 14),
          Text(l.requiredAppsHelp(classroom.rules.requiredApps)),
          if (member?.isStaff == true) ...[
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ClassDropButton(
                onPressed: () => context.push('/professor'),
                icon: Icons.school_outlined,
                label: l.manageProgress,
              ),
            ),
          ],
          const SizedBox(height: 24),
          SectionHeading(l.availableInStore),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.apps_outlined),
                  title: Text(l.publishedApps),
                  trailing: Text(l.number(published.length)),
                ),
                ListTile(
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: Text(l.packageFiles),
                  trailing: Text(l.number(buildCount)),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(l.screenshots),
                  trailing: Text(l.number(screenshots)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionHeading(l.classContributions),
          ContributionHeatmap(counts: classroom.activity()),
        ],
      ),
    );
  }
}

class ProfessorScreen extends ConsumerStatefulWidget {
  const ProfessorScreen({super.key});

  @override
  ConsumerState<ProfessorScreen> createState() => _ProfessorScreenState();
}

class _ProfessorScreenState extends ConsumerState<ProfessorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _required;
  late final TextEditingController _target;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final rules = ref.read(classroomProvider).rules;
    _required = TextEditingController(text: rules.requiredApps.toString());
    _target = TextEditingController(text: rules.targetStudents?.toString());
  }

  @override
  void dispose() {
    _required.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final rules = ProgressRules(
      requiredApps: int.parse(latinDigits(_required.text)),
      targetStudents: int.tryParse(latinDigits(_target.text)),
    );
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await ref.read(classroomStoreProvider.notifier).updateRules(rules);
      if (mounted) showNotice(context, context.l10n.progressSaved);
    } catch (error) {
      if (mounted) showNotice(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final classroom = ref.watch(classroomProvider);
    final l = context.l10n;
    final member = ref.watch(currentMemberProvider);
    final hidden = classroom.projects.where((project) => project.hidden);
    final students = classroom.students.length;
    final digits = FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]'));
    return Scaffold(
      appBar: AppBar(
        leading: const RouteBackButton('/admin'),
        title: Text(l.classProgress),
      ),
      body: PageList(
        maxWidth: 744,
        children: [
          PageHeading(l.manageProgress, l.manageProgressDescription),
          const SizedBox(height: 18),
          ProgressCard(classroom: classroom, member: member),
          const SizedBox(height: 24),
          SectionHeading(l.milestoneSettings),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _required,
                      enabled: !_saving,
                      keyboardType: TextInputType.number,
                      inputFormatters: [digits],
                      decoration: InputDecoration(
                        labelText: l.appsRequiredPerStudent,
                        errorMaxLines: 2,
                      ),
                      validator: (value) {
                        final count =
                            int.tryParse(latinDigits(value ?? '')) ?? 0;
                        return count < 1 || count > 1000 ? l.minimumApps : null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _target,
                      enabled: !_saving && students > 0,
                      keyboardType: TextInputType.number,
                      inputFormatters: [digits],
                      decoration: InputDecoration(
                        labelText: l.studentsRequired,
                        hintText: students == 0
                            ? l.noStudentTarget
                            : l.allStudents(l.number(students)),
                        errorMaxLines: 2,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return null;
                        final target = int.tryParse(latinDigits(value)) ?? 0;
                        return target < 1 || target > students
                            ? l.targetRange(l.number(students))
                            : null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ClassDropButton(
                        onPressed: _saving ? null : _save,
                        label: _saving ? l.saving : l.saveProgress,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SectionHeading(l.studentSubmissions),
          Card(
            child: Column(
              children: [
                if (students == 0) ListTile(title: Text(l.noStudents)),
                for (final student in classroom.students)
                  ListTile(
                    onTap: () => context.push('/users/${student.id}'),
                    leading: MemberAvatar(member: student),
                    title: Text(
                      student.name,
                      textDirection: contentDirection(student.name),
                    ),
                    subtitle: Text(
                      l.numberRatio(
                        l.number(classroom.validApps(student.id)),
                        l.number(classroom.rules.requiredApps),
                      ),
                    ),
                    trailing: StatusBadge(
                      classroom.isFinished(student.id)
                          ? l.finished
                          : l.inProgress,
                    ),
                  ),
              ],
            ),
          ),
          if (hidden.isNotEmpty) ...[
            const SizedBox(height: 24),
            SectionHeading(l.hiddenBuilds),
            for (final project in hidden) ...[
              ProjectRow(
                project: project,
                author: classroom.member(project.ownerId)?.name ?? l.classmate,
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}
