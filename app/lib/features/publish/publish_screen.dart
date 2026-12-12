import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/api.dart';
import '../../core/attachments.dart';
import '../../core/localization.dart';
import '../../core/theme.dart';
import '../../data/classroom.dart';
import '../../data/models.dart';
import '../../data/session.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';

class PublishScreen extends ConsumerWidget {
  const PublishScreen({super.key, this.projectId});

  final String? projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final editing = projectId != null;
    final project = editing
        ? ref.watch(classroomProvider).project(int.tryParse(projectId!))
        : null;
    final viewer = ref.watch(sessionProvider).value?.id;
    return Scaffold(
      appBar: editing
          ? AppBar(
              leading: RouteBackButton(
                project == null ? '/apps' : '/apps/${project.id}',
              ),
              title: Text(l.editBuild),
            )
          : const ClassroomHeader(),
      body: editing && (project == null || project.ownerId != viewer)
          ? PageList(
              children: [
                EmptyState(
                  icon: Icons.edit_off_outlined,
                  title: l.buildCantBeEdited,
                  message: l.editRequirements,
                ),
              ],
            )
          : _PublishForm(
              key: ValueKey((viewer, project?.id)),
              project: project,
            ),
    );
  }
}

enum _PublishStep { basics, package, screenshots, video, review }

class _PublishForm extends ConsumerStatefulWidget {
  const _PublishForm({super.key, required this.project});

  final Project? project;

  @override
  ConsumerState<_PublishForm> createState() => _PublishFormState();
}

class _PublishFormState extends ConsumerState<_PublishForm> {
  static const _maxScreenshots = 5;

  var _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _demoLink;
  late final TextEditingController _repository;
  late final List<Artwork> _screenshots;
  Artwork? _icon;
  BuildFile? _build;
  BuildFile? _demoFile;
  _PublishStep _step = _PublishStep.basics;
  String _publicationKey = const Uuid().v4();
  bool _picking = false;
  bool _saving = false;
  bool _needsScreenshot = false;
  String? _error;

  bool get _busy => _picking || _saving;

  @override
  void initState() {
    super.initState();
    final project = widget.project;
    _title = TextEditingController(text: project?.title);
    _description = TextEditingController(text: project?.description);
    _demoLink = TextEditingController(text: project?.demoLink?.toString());
    _repository = TextEditingController(text: project?.repository?.toString());
    _screenshots = [...?project?.screenshots];
    _icon = project?.icon;
    _build = project?.build;
    _demoFile = project?.demoFile;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _demoLink.dispose();
    _repository.dispose();
    super.dispose();
  }

  void _goTo(_PublishStep step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      // Each step creates a new scroll view and must own its form subtree.
      _form = GlobalKey<FormState>();
      _error = null;
      _needsScreenshot = false;
    });
  }

  void _next() {
    if (_busy || _form.currentState?.validate() != true) return;
    if (_step == _PublishStep.screenshots && _screenshots.isEmpty) {
      setState(() => _needsScreenshot = true);
      return;
    }
    if (_step == _PublishStep.review) {
      _save();
    } else {
      _goTo(_PublishStep.values[_step.index + 1]);
    }
  }

  Future<void> _save() async {
    final project = widget.project;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final int id;
    try {
      id = await ref
          .read(classroomStoreProvider.notifier)
          .saveProject(
            id: project?.id,
            publicationKey: _publicationKey,
            title: _title.text,
            description: _description.text,
            icon: _icon,
            screenshots: List.of(_screenshots),
            build: _build,
            demoFile: _demoFile,
            demoLink: _webLink(_demoLink.text),
            repository: _webLink(_repository.text),
          );
    } catch (error) {
      if (mounted) setState(() => _error = apiErrorMessage(context, error));
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    final l = context.l10n;
    final visible = TickerMode.getNotifier(context).value;
    if (visible) {
      showNotice(context, project == null ? l.buildPublished : l.buildUpdated);
    }
    if (project != null) {
      if (!visible) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/apps/$id');
      }
      return;
    }
    _title.clear();
    _description.clear();
    _demoLink.clear();
    _repository.clear();
    _screenshots.clear();
    _icon = null;
    _build = null;
    _demoFile = null;
    _publicationKey = const Uuid().v4();
    _goTo(_PublishStep.basics);
    if (visible) context.push('/apps/$id');
  }

  Future<void> _pick<T>(
    Future<T?> Function() select,
    ValueChanged<T> attach,
  ) async {
    if (_busy) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final selection = await select();
      if (mounted && selection != null) setState(() => attach(selection));
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception {
      if (mounted) {
        setState(() => _error = context.l10n.fileOpenFailed);
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = context.l10n;
    final (title, description) = switch (_step) {
      _PublishStep.basics => (l.nameYourApp, l.nameAppHelp),
      _PublishStep.package => (l.iconAndBuildFile, l.iconAndBuildHelp),
      _PublishStep.screenshots => (l.appScreenshots, l.screenshotsHelp),
      _PublishStep.video => (l.demoVideo, l.videoHelp),
      _PublishStep.review => (l.reviewBuild, l.reviewBuildHelp),
    };
    final notice =
        _error ?? (_needsScreenshot ? l.addScreenshotRequired : null);
    final editing = widget.project != null;
    final first = _step == _PublishStep.basics;
    final last = _step == _PublishStep.review;
    return PageList(
      key: ValueKey(_step),
      maxWidth: 680,
      children: [
        PageHeading(
          editing ? l.updateYourApp : l.publishApp,
          editing ? l.editBuildDescription : l.publishDescription,
        ),
        const SizedBox(height: 14),
        Semantics(
          liveRegion: true,
          child: Text(
            l.stepCount(
              l.number(_step.index + 1),
              l.number(_PublishStep.values.length),
            ),
            style: metadataStyle(context),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          spacing: 4,
          children: [
            for (final step in _PublishStep.values)
              Expanded(
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: step.index <= _step.index
                        ? colors.primary
                        : colors.surfaceContainerHighest,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          semanticContainer: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeading(title),
                  Text(description),
                  const SizedBox(height: 16),
                  ...switch (_step) {
                    _PublishStep.basics => _basicsFields(l),
                    _PublishStep.package => _packageFields(l),
                    _PublishStep.screenshots => _screenshotFields(l),
                    _PublishStep.video => _videoFields(l),
                    _PublishStep.review => _reviewFields(l),
                  },
                  if (_busy) ...[
                    const SizedBox(height: 12),
                    ClassDropProgressBar(
                      label: _saving ? l.uploadingFiles : l.readingFiles,
                    ),
                  ],
                  if (notice != null) ...[
                    const SizedBox(height: 12),
                    FormNotice(notice),
                  ],
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: first
                        ? WrapAlignment.end
                        : WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (!first)
                        ClassDropButton.outlined(
                          onPressed: _busy
                              ? null
                              : () =>
                                    _goTo(_PublishStep.values[_step.index - 1]),
                          label: l.back,
                        ),
                      ClassDropButton(
                        onPressed: _busy ? null : _next,
                        trailingIcon: last ? Icons.check : Icons.arrow_forward,
                        label: _saving
                            ? l.saving
                            : last
                            ? (editing ? l.saveChanges : l.publishApp)
                            : l.nextStep,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _basicsFields(AppLocalizations l) => [
    TextFormField(
      controller: _title,
      maxLength: 100,
      textInputAction: TextInputAction.next,
      textDirection: contentDirection(_title.text, Directionality.of(context)),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(labelText: l.appName),
      validator: (value) =>
          (value ?? '').trim().isEmpty ? l.appNameRequired : null,
    ),
    const SizedBox(height: 8),
    TextFormField(
      controller: _description,
      minLines: 3,
      maxLines: 5,
      maxLength: 1600,
      textCapitalization: TextCapitalization.sentences,
      textDirection: contentDirection(
        _description.text,
        Directionality.of(context),
      ),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(labelText: l.shortDescription),
      validator: (value) =>
          (value ?? '').trim().isEmpty ? l.descriptionRequired : null,
    ),
  ];

  List<Widget> _packageFields(AppLocalizations l) => [
    ListTile(
      contentPadding: EdgeInsets.zero,
      leading: SizedBox.square(
        dimension: 44,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ArtworkView(_icon, fallbackIcon: Icons.apps),
        ),
      ),
      title: Text(_icon == null ? l.chooseAppIcon : l.replaceAppIcon),
      subtitle: Text(l.imageLimit(l.number(2))),
      onTap: _busy
          ? null
          : () => _pick(() => pickArtwork(l, maxMB: 2), (icon) => _icon = icon),
      trailing: _icon == null
          ? null
          : _removeButton(l.removeAppIcon, () => _icon = null),
    ),
    const Divider(),
    ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.inventory_2_outlined),
      title: Text(_build == null ? l.chooseBuildFile : l.replaceBuildFile),
      subtitle: Text(
        _build == null
            ? l.packageLimit
            : '${_build!.name} · ${l.fileSize(_build!.bytes)}',
      ),
      onTap: _busy
          ? null
          : () => _pick(
              () => pickBuildFile(
                l,
                extensions: const ['apk', 'zip'],
                maxMB: 200,
              ),
              (file) => _build = file,
            ),
      trailing: _build == null
          ? null
          : _removeButton(l.removeBuildFile, () => _build = null),
    ),
  ];

  List<Widget> _screenshotFields(AppLocalizations l) => [
    for (final (index, screenshot) in _screenshots.indexed)
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: 40,
            height: 50,
            child: ArtworkView(screenshot),
          ),
        ),
        title: Text(l.screenshotNumber(l.number(index + 1))),
        subtitle: Text(
          screenshot.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: _removeButton(
          l.removeScreenshot(l.number(index + 1)),
          () => _screenshots.removeAt(index),
        ),
      ),
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: ClassDropButton.outlined(
        onPressed: _busy || _screenshots.length == _maxScreenshots
            ? null
            : () => _pick(
                () => pickScreenshots(l, _maxScreenshots - _screenshots.length),
                (images) {
                  _screenshots.addAll(images);
                  if (images.isNotEmpty) _needsScreenshot = false;
                },
              ),
        icon: Icons.add_photo_alternate_outlined,
        label: l.addScreenshots,
      ),
    ),
    const SizedBox(height: 6),
    Text(
      l.screenshotLimit(
        l.number(_screenshots.length),
        l.number(_maxScreenshots),
      ),
      style: metadataStyle(context),
    ),
  ];

  List<Widget> _videoFields(AppLocalizations l) => [
    ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.videocam_outlined),
      title: Text(_demoFile == null ? l.chooseVideo : l.replaceVideo),
      subtitle: Text(
        _demoFile == null
            ? l.videoLimit
            : '${_demoFile!.name} · ${l.fileSize(_demoFile!.bytes)}',
      ),
      onTap: _busy
          ? null
          : () => _pick(
              () => pickBuildFile(l, extensions: const ['mp4'], maxMB: 100),
              (file) {
                _demoFile = file;
                _demoLink.clear();
              },
            ),
      trailing: _demoFile == null
          ? null
          : _removeButton(l.removeVideo, () => _demoFile = null),
    ),
    if (_demoFile == null) ...[
      const SizedBox(height: 12),
      TextFormField(
        controller: _demoLink,
        textDirection: TextDirection.ltr,
        keyboardType: TextInputType.url,
        decoration: InputDecoration(
          labelText: l.videoLinkLabel,
          hintText: 'https://…',
          hintTextDirection: TextDirection.ltr,
          errorMaxLines: 2,
        ),
        validator: _validateLink,
      ),
    ],
  ];

  List<Widget> _reviewFields(AppLocalizations l) => [
    Text(
      _title.text.trim(),
      textDirection: contentDirection(_title.text),
      style: Theme.of(context).textTheme.titleMedium,
    ),
    const SizedBox(height: 4),
    Text(
      _description.text.trim(),
      textDirection: contentDirection(_description.text),
    ),
    const SizedBox(height: 12),
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        StatusBadge(l.screenshotCount(_screenshots.length)),
        StatusBadge(
          _build == null
              ? l.noBuildFile
              : '${_build!.extension} · ${l.fileSize(_build!.bytes)}',
        ),
        if (_demoFile != null || _demoLink.text.trim().isNotEmpty)
          StatusBadge(l.demoVideo),
      ],
    ),
    const SizedBox(height: 16),
    TextFormField(
      controller: _repository,
      enabled: !_saving,
      textDirection: TextDirection.ltr,
      keyboardType: TextInputType.url,
      decoration: InputDecoration(
        labelText: l.repositoryUrl,
        hintText: 'https://…',
        hintTextDirection: TextDirection.ltr,
        errorMaxLines: 2,
      ),
      validator: _validateLink,
    ),
  ];

  IconButton _removeButton(String label, VoidCallback remove) => IconButton(
    tooltip: label,
    icon: const Icon(Icons.close),
    onPressed: _busy ? null : () => setState(remove),
  );

  Uri? _webLink(String input) {
    final value = input.trim();
    if (value.length > 2048 || RegExp(r'[\s\x00-\x1f\\]').hasMatch(value)) {
      return null;
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri;
  }

  String? _validateLink(String? input) {
    if (input == null || input.trim().isEmpty || _webLink(input) != null) {
      return null;
    }
    return context.l10n.linkFormat;
  }
}
