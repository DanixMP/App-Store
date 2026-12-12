import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/localization.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/layout.dart';

class ProjectFactsCard extends StatefulWidget {
  const ProjectFactsCard({super.key, required this.project});

  final Project project;

  @override
  State<ProjectFactsCard> createState() => _ProjectFactsCardState();
}

class _ProjectFactsCardState extends State<ProjectFactsCard> {
  ImageProvider<Object>? _preview;
  ImageStream? _previewStream;
  Color? _tint;
  late final _listener = ImageStreamListener(
    _readPreview,
    onError: (_, _) => _stopListening(),
  );

  @override
  void initState() {
    super.initState();
    _updatePreview();
  }

  @override
  void didUpdateWidget(ProjectFactsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updatePreview();
  }

  void _updatePreview() {
    final preview = ArtworkView.providerFor(widget.project.preview);
    if (preview == _preview) return;
    _stopListening();
    _preview = preview;
    _tint = null;
    if (preview == null) return;

    final stream = preview.resolve(ImageConfiguration.empty);
    _previewStream = stream;
    stream.addListener(_listener);
  }

  Future<void> _readPreview(ImageInfo frame, bool _) async {
    final preview = _preview;
    _stopListening();
    try {
      final tint = await _sampleTint(frame.image);
      if (mounted && preview == _preview && tint != null) {
        setState(() => _tint = tint);
      }
    } catch (_) {
      // Leave the card neutral if the image pixels cannot be read.
    } finally {
      frame.dispose();
    }
  }

  void _stopListening() {
    _previewStream?.removeListener(_listener);
    _previewStream = null;
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final surface = theme.cardTheme.color ?? colors.surfaceContainerLow;
    final tint = _tint;
    // Keep the theme's text colors legible over any screenshot hue.
    final tintStrength = theme.brightness == Brightness.dark ? 0.25 : 0.22;
    final gradient = tint == null
        ? null
        : LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [Color.lerp(surface, tint, tintStrength)!, surface],
          );
    final separator = colors.onSurface.withValues(alpha: 0.2);
    final l = context.l10n;
    final build = widget.project.build;
    final file = _Fact(
      l.buildFile,
      build == null
          ? l.noneAttached
          : '${build.extension} · ${l.fileSize(build.bytes)}',
    );
    final updated = _Fact(
      l.lastUpdated,
      DateFormat.yMMMd(l.localeName).format(widget.project.updatedAt.toLocal()),
    );

    return Card(
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: gradient),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
            if (constraints.maxWidth < 256 * textScale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  file,
                  Divider(
                    height: 1,
                    color: separator,
                    indent: 16,
                    endIndent: 16,
                  ),
                  updated,
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: file),
                  VerticalDivider(
                    width: 1,
                    color: separator,
                    indent: 12,
                    endIndent: 12,
                  ),
                  Expanded(child: updated),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 3),
          Text(value, style: metadataStyle(context)),
        ],
      ),
    ),
  );
}

Future<Color?> _sampleTint(ui.Image image) async {
  // Read a thumbnail rather than copying the full screenshot into Dart.
  const size = 24;
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
    Paint()..filterQuality = FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  ui.Image? thumbnail;
  try {
    thumbnail = await picture.toImage(size, size);
    final pixels = await thumbnail.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    return pixels == null ? null : _pixelTint(pixels);
  } finally {
    thumbnail?.dispose();
    picture.dispose();
  }
}

Color? _pixelTint(ByteData pixels) {
  var red = 0;
  var green = 0;
  var blue = 0;
  var totalWeight = 0;
  for (var i = 0; i < pixels.lengthInBytes; i += 4) {
    final r = pixels.getUint8(i);
    final g = pixels.getUint8(i + 1);
    final b = pixels.getUint8(i + 2);
    final spread = math.max(r, math.max(g, b)) - math.min(r, math.min(g, b));
    // Gray and transparent areas should not drown out the screenshot's color.
    if (spread < 10) continue;
    final weight = (spread * pixels.getUint8(i + 3)).toInt();
    red += r * weight;
    green += g * weight;
    blue += b * weight;
    totalWeight += weight;
  }
  if (totalWeight == 0) return null;

  final average = Color.fromARGB(
    255,
    (red / totalWeight).round(),
    (green / totalWeight).round(),
    (blue / totalWeight).round(),
  );
  return HSLColor.fromColor(average).withLightness(0.5).toColor();
}
