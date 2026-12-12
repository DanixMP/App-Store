import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/attachments.dart';
import '../../core/localization.dart';
import '../../data/classroom.dart';
import '../../data/models.dart';
import '../../widgets/banner_patterns.dart';
import '../../widgets/banner_studio.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _bio;
  Artwork? _avatar;
  Artwork? _banner;
  BannerDesign? _bannerDesign;
  bool _picking = false;
  bool _saving = false;
  String? _error;

  bool get _busy => _picking || _saving;

  @override
  void initState() {
    super.initState();
    final member = ref.read(currentMemberProvider);
    _bio = TextEditingController(text: member?.bio);
    _avatar = member?.avatar;
    _banner = member?.banner;
  }

  @override
  void dispose() {
    _bio.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto({required bool banner}) async {
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final artwork = await pickArtwork(context.l10n, maxMB: banner ? 4 : 2);
      if (mounted && artwork != null) {
        setState(() {
          if (banner) {
            _banner = artwork;
            _bannerDesign = null;
          } else {
            _avatar = artwork;
          }
        });
      }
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

  Future<void> _openBannerStudio() async {
    if (_busy) return;
    final memberId = ref.read(currentMemberProvider)?.id ?? 0;
    final result = await showBannerStudio(
      context,
      initial: _bannerDesign ?? BannerDesign.suggested(memberId),
      hasBanner: _banner != null,
    );
    if (!mounted || result == null) return;
    switch (result) {
      case BannerStudioRemoval():
        setState(() {
          _banner = null;
          _bannerDesign = null;
          _error = null;
        });
      case BannerStudioChoice(:final design):
        setState(() {
          _picking = true;
          _error = null;
        });
        try {
          final bytes = await encodeBannerPng(design);
          if (!mounted) return;
          setState(() {
            _banner = Artwork.memory(bytes, 'banner.png');
            _bannerDesign = design;
          });
        } catch (_) {
          if (mounted) {
            setState(() => _error = context.l10n.bannerStudioFailed);
          }
        } finally {
          if (mounted) setState(() => _picking = false);
        }
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(classroomStoreProvider.notifier)
          .updateProfile(bio: _bio.text, avatar: _avatar, banner: _banner);
    } catch (error) {
      if (mounted) setState(() => _error = apiErrorMessage(context, error));
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    showNotice(context, context.l10n.profileUpdated);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        leading: const RouteBackButton('/profile'),
        title: Text(l.editProfile),
      ),
      body: PageList(
        maxWidth: 600,
        children: [
          PageHeading(l.editProfile, l.editProfileDescription),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: SizedBox.square(
                      dimension: 48,
                      child: ClipOval(
                        child: ArtworkView(
                          _avatar,
                          fallbackIcon: Icons.person_outline,
                        ),
                      ),
                    ),
                    title: Text(
                      _avatar == null
                          ? l.chooseProfilePhoto
                          : l.replaceProfilePhoto,
                    ),
                    subtitle: Text(l.imageLimit(l.number(2))),
                    onTap: _busy ? null : () => _choosePhoto(banner: false),
                    trailing: _avatar == null
                        ? null
                        : IconButton(
                            tooltip: l.removeProfilePhoto,
                            onPressed: _busy
                                ? null
                                : () => setState(() => _avatar = null),
                            icon: const Icon(Icons.close),
                          ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l.banner,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l.bannerStudioDescription,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            if (_banner != null)
                              IconButton(
                                tooltip: l.removeBanner,
                                onPressed: _busy
                                    ? null
                                    : () => setState(() {
                                        _banner = null;
                                        _bannerDesign = null;
                                      }),
                                icon: const Icon(Icons.close),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: AspectRatio(
                            aspectRatio: 3,
                            child: _banner == null
                                ? const _EmptyBanner()
                                : Semantics(
                                    image: true,
                                    label: l.bannerPreview,
                                    child: ExcludeSemantics(
                                      child: ArtworkView(_banner),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ClassDropButton.outlined(
                              onPressed: _busy ? null : _openBannerStudio,
                              icon: Icons.palette_outlined,
                              label: _banner == null
                                  ? l.chooseBanner
                                  : l.replaceBanner,
                            ),
                            ClassDropButton.text(
                              onPressed: _busy
                                  ? null
                                  : () => _choosePhoto(banner: true),
                              icon: Icons.upload_outlined,
                              label: l.bannerUploadPhoto,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l.imageLimit(l.number(4)),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  if (_busy) ...[
                    const SizedBox(height: 12),
                    ClassDropProgressBar(
                      label: _saving ? l.uploadingFiles : l.readingFiles,
                    ),
                  ],
                  if (_error case final error?) ...[
                    const SizedBox(height: 12),
                    FormNotice(error),
                  ],
                  const SizedBox(height: 16),
                  TextField(
                    controller: _bio,
                    enabled: !_saving,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 400,
                    textCapitalization: TextCapitalization.sentences,
                    textDirection: contentDirection(
                      _bio.text,
                      Directionality.of(context),
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(labelText: l.bio),
                  ),
                  const SizedBox(height: 12),
                  ClassDropButton(
                    onPressed: _busy ? null : _save,
                    label: _saving ? l.saving : l.saveProfile,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyBanner extends StatelessWidget {
  const _EmptyBanner();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [colors.surfaceContainerHigh, colors.surfaceContainerLow],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.palette_outlined,
          color: colors.onSurfaceVariant,
          size: 28,
        ),
      ),
    );
  }
}
