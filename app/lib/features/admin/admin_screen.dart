import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/api.dart';
import '../../core/localization.dart';
import '../../core/theme.dart';
import '../../data/admin.dart';
import '../../data/session.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';
import '../apps/project_screen.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  int? _classId;
  bool _addingClass = false;
  bool _openingClass = false;

  Future<void> _openClass(Account viewer, int id, VoidCallback open) async {
    setState(() => _openingClass = true);
    try {
      final selected = await ref
          .read(sessionProvider.notifier)
          .selectClass(viewer, id);
      if (mounted && selected) open();
    } catch (error) {
      if (mounted) showNotice(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _openingClass = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewer = ref.watch(sessionProvider).value;
    if (viewer == null || !viewer.isStaff) {
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final provider = adminOverviewProvider(viewer);
    final overview = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(l.adminPanel),
        actions: [
          IconButton(
            tooltip: l.adminRefresh,
            onPressed: overview.isLoading
                ? null
                : () => ref.invalidate(provider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: PageList(
        maxWidth: 800,
        children: [
          PageHeading(l.adminRoster, l.adminRosterDescription),
          const SizedBox(height: 16),
          if (_addingClass)
            _AddClassForm(
              viewer: viewer,
              onCancel: () => setState(() => _addingClass = false),
              onCreated: (id) {
                setState(() {
                  _addingClass = false;
                  _classId = id;
                });
                showNotice(context, context.l10n.classAdded);
              },
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ClassDropButton(
                onPressed: _openingClass
                    ? null
                    : () => setState(() => _addingClass = true),
                icon: Icons.add,
                label: l.addClass,
              ),
            ),
          const SizedBox(height: 16),
          ...overview.when(
            data: (data) => _roster(viewer, data),
            loading: () => [
              Center(
                child: CircularProgressIndicator(semanticsLabel: l.loading),
              ),
            ],
            error: (error, _) => [
              EmptyState(
                icon: Icons.people_outline,
                title: l.adminUnavailable,
                message: apiErrorMessage(context, error),
                action: ClassDropButton(
                  onPressed: () => ref.invalidate(provider),
                  label: l.retry,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _roster(Account viewer, AdminOverview overview) {
    final l = context.l10n;
    final filter = _classId ?? viewer.classId;
    final selected = overview.classes.containsKey(filter) ? filter : null;
    final openClass =
        selected ??
        (overview.classes.length == 1 ? overview.classes.keys.first : null);
    final accounts = overview.accounts
        .where(
          (account) => selected == null || account.classIds.contains(selected),
        )
        .toList();
    final students = accounts.where((account) => account.isStudent).toList();
    final staff = accounts.where((account) => !account.isStudent).toList();
    final uploads = accounts
        .expand((account) => account.uploads)
        .where((upload) => selected == null || upload.classId == selected);
    final classNames = overview.classes.length > 1 && selected == null
        ? overview.classes
        : const <int, String>{};
    void openUpload(int id) => context.push('/admin/apps/$id');

    return [
      if (overview.classes.isNotEmpty) ...[
        DropdownButtonFormField<int>(
          initialValue: selected ?? 0,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.adminClassFilter),
          items: [
            DropdownMenuItem(value: 0, child: Text(l.adminAllClasses)),
            for (final entry in overview.classes.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(
                  entry.value,
                  textDirection: contentDirection(entry.value),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: _openingClass
              ? null
              : (id) => setState(() => _classId = id),
        ),
        const SizedBox(height: 8),
      ],
      if (openClass != null)
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            ClassDropButton.outlined(
              onPressed: _openingClass
                  ? null
                  : () => _openClass(
                      viewer,
                      openClass,
                      () => context.push('/professor'),
                    ),
              icon: Icons.school_outlined,
              label: l.manageProgress,
            ),
            ClassDropButton.text(
              onPressed: _openingClass
                  ? null
                  : () => _openClass(
                      viewer,
                      openClass,
                      () => context.go('/apps'),
                    ),
              icon: Icons.apps_outlined,
              label: l.browseApps,
            ),
          ],
        ),
      if (overview.classes.isEmpty)
        EmptyState(
          icon: Icons.school_outlined,
          title: l.emptyClasses,
          message: l.adminNoClassesDescription,
        )
      else ...[
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusBadge(l.adminStudentTotal(students.length)),
            StatusBadge(l.adminUploadTotal(uploads.length)),
            StatusBadge(
              l.adminHiddenTotal(
                uploads.where((upload) => upload.hidden).length,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _AccountSection(
          title: l.adminStudents,
          empty: l.noStudents,
          accounts: students,
          classNames: classNames,
          classId: selected,
          onOpenUpload: openUpload,
        ),
      ],
      const SizedBox(height: 24),
      _AccountSection(
        title: l.adminStaff,
        empty: l.adminNoStaff,
        accounts: staff,
        classNames: classNames,
        classId: selected,
        onOpenUpload: openUpload,
      ),
    ];
  }
}

class _AddClassForm extends ConsumerStatefulWidget {
  const _AddClassForm({
    required this.viewer,
    required this.onCancel,
    required this.onCreated,
  });

  final Account viewer;
  final VoidCallback onCancel;
  final ValueChanged<int> onCreated;

  @override
  ConsumerState<_AddClassForm> createState() => _AddClassFormState();
}

class _AddClassFormState extends ConsumerState<_AddClassForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  bool _saving = false;
  Object? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      final id = await ref
          .read(sessionProvider.notifier)
          .createClass(widget.viewer, _name.text.trim());
      if (mounted && id != null) widget.onCreated(id);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                enabled: !_saving,
                textInputAction: TextInputAction.done,
                textDirection: contentDirection(
                  _name.text,
                  Directionality.of(context),
                ),
                decoration: InputDecoration(
                  labelText: l.className,
                  errorMaxLines: 3,
                  errorText: _error == null
                      ? null
                      : apiErrorMessage(context, _error!),
                ),
                onChanged: (_) => setState(() => _error = null),
                onFieldSubmitted: (_) => _create(),
                validator: (value) {
                  final length = (value ?? '').trim().runes.length;
                  return length < 1 || length > 100 ? l.classNameInvalid : null;
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ClassDropButton(
                    onPressed: _saving ? null : _create,
                    label: _saving ? l.saving : l.addClass,
                  ),
                  ClassDropButton.text(
                    onPressed: _saving ? null : widget.onCancel,
                    label: l.cancel,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountSection extends StatelessWidget {
  const _AccountSection({
    required this.title,
    required this.empty,
    required this.accounts,
    required this.classNames,
    required this.classId,
    required this.onOpenUpload,
  });

  final String title;
  final String empty;
  final List<AdminAccount> accounts;
  final Map<int, String> classNames;
  final int? classId;
  final ValueChanged<int> onOpenUpload;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SectionHeading(title),
      Card(
        child: Column(
          children: [
            if (accounts.isEmpty) ListTile(title: Text(empty)),
            for (final (index, account) in accounts.indexed) ...[
              if (index > 0) const Divider(height: 1),
              _AccountTile(
                key: PageStorageKey(account.id),
                account: account,
                classNames: account.classIds
                    .map((id) => classNames[id])
                    .whereType<String>(),
                uploads: account.uploads.where(
                  (upload) => classId == null || upload.classId == classId,
                ),
                onOpenUpload: onOpenUpload,
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    super.key,
    required this.account,
    required this.classNames,
    required this.uploads,
    required this.onOpenUpload,
  });

  final AdminAccount account;
  final Iterable<String> classNames;
  final Iterable<AdminUpload> uploads;
  final ValueChanged<int> onOpenUpload;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final style = metadataStyle(context);
    final date = DateFormat.yMMMd(l.localeName);
    final creator = account.createdBy;
    final source = switch (account.createdVia) {
      'signup' => l.adminSelfSignup,
      'cli' =>
        creator == null
            ? l.adminCli
            : l.adminCliOperator('\u2068$creator\u2069'),
      _ => l.adminEnrollmentUnknown,
    };
    return ExpansionTile(
      title: Text(account.name, textDirection: contentDirection(account.name)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '@${account.username}',
                  style: style,
                  textDirection: TextDirection.ltr,
                ),
                for (final name in classNames)
                  Text(
                    name,
                    style: style,
                    textDirection: contentDirection(name),
                  ),
                if (!account.isSuperAdmin || uploads.isNotEmpty)
                  Text(l.appCount(uploads.length), style: style),
                if (!account.isStudent)
                  StatusBadge(
                    account.isSuperAdmin ? l.adminSuperAdmin : l.professor,
                  ),
                if (!account.isActive) StatusBadge(l.adminInactive),
              ],
            ),
            Text(l.adminAddedBy(source)),
          ],
        ),
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
      children: [
        Wrap(
          spacing: 20,
          runSpacing: 6,
          children: [
            if (account.studentId case final id?)
              Text(l.adminStudentNumber('\u2066$id\u2069'), style: style),
            if (account.createdAt case final created?)
              Text(
                l.adminAddedOn(date.format(created.toLocal())),
                style: style,
              ),
          ],
        ),
        if (!account.isSuperAdmin || uploads.isNotEmpty) ...[
          const SizedBox(height: 12),
          if (uploads.isEmpty) Text(l.adminNoUploads, style: style),
          for (final upload in uploads)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.apps_outlined),
              title: Text(
                upload.title,
                textDirection: contentDirection(upload.title),
              ),
              subtitle: Text(
                '${upload.hidden ? l.hiddenFromClass : l.adminVisible} · ${date.format(upload.updatedAt.toLocal())}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onOpenUpload(upload.id),
            ),
        ],
      ],
    );
  }
}

class AdminSubmissionScreen extends ConsumerWidget {
  const AdminSubmissionScreen({super.key, required this.id});

  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewer = ref.watch(sessionProvider).value;
    if (viewer == null || !viewer.isStaff) {
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final appBar = AppBar(
      leading: const RouteBackButton('/admin'),
      title: Text(l.buildDetails),
    );

    Widget unavailable(String message, {VoidCallback? retry}) => Scaffold(
      appBar: appBar,
      body: PageList(
        children: [
          EmptyState(
            icon: Icons.apps_outlined,
            title: l.buildUnavailable,
            message: message,
            action: retry == null
                ? null
                : ClassDropButton(onPressed: retry, label: l.retry),
          ),
        ],
      ),
    );

    final projectId = id;
    if (projectId == null) return unavailable(l.buildNotInCatalog);
    final provider = adminProjectProvider((viewer, projectId));
    return ref
        .watch(provider)
        .when(
          data: (data) => ProjectDetails(
            project: data.project,
            backRoute: '/admin',
            canModerate: viewer.isStaff,
            classId: data.classId,
            onChanged: () {
              ref.invalidate(provider);
              ref.invalidate(adminOverviewProvider(viewer));
            },
            author: Text(
              data.author,
              textDirection: contentDirection(data.author),
            ),
          ),
          loading: () => Scaffold(
            appBar: appBar,
            body: Center(
              child: CircularProgressIndicator(semanticsLabel: l.loading),
            ),
          ),
          error: (error, _) => unavailable(
            apiErrorMessage(context, error),
            retry: () => ref.invalidate(provider),
          ),
        );
  }
}
