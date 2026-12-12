import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';

import '../data/models.dart';
import 'localization.dart';

const _imageExtensions = ['png', 'jpg', 'jpeg', 'webp'];

Future<Artwork?> pickArtwork(AppLocalizations l, {required int maxMB}) async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: _imageExtensions,
  );
  return file == null ? null : _readImage(l, file, maxMB);
}

Future<List<Artwork>> pickScreenshots(AppLocalizations l, int remaining) async {
  final files = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: _imageExtensions,
  );
  if (files.length > remaining) {
    throw FormatException(l.screenshotsRemaining(remaining));
  }
  return [for (final file in files) await _readImage(l, file, 5)];
}

Future<BuildFile?> pickBuildFile(
  AppLocalizations l, {
  required List<String> extensions,
  required int maxMB,
}) async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: extensions,
  );
  if (file == null) return null;
  final length = await _validatedLength(l, file, extensions, maxMB);
  return BuildFile.local(file.name, length, file.readAsByteStream);
}

Future<Artwork> _readImage(
  AppLocalizations l,
  PlatformFile file,
  int maxMB,
) async {
  final expectedLength = await _validatedLength(
    l,
    file,
    _imageExtensions,
    maxMB,
  );
  final bytes = await file.readAsBytes();
  if (bytes.length != expectedLength) {
    throw FormatException(l.fileChanged);
  }
  try {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 1,
      targetHeight: 1,
    );
    try {
      (await codec.getNextFrame()).image.dispose();
    } finally {
      codec.dispose();
    }
  } on Exception {
    throw FormatException(l.badImage);
  }
  return Artwork.memory(bytes, file.name);
}

Future<int> _validatedLength(
  AppLocalizations l,
  PlatformFile file,
  List<String> extensions,
  int maxMB,
) async {
  if (!extensions.contains(file.extension?.toLowerCase())) {
    final formats = extensions
        .map((extension) => extension.toUpperCase())
        .join(', ');
    throw FormatException(l.fileFormat(formats));
  }
  final length = await file.length();
  if (length == null || length == 0) {
    throw FormatException(l.fileEmpty);
  }
  if (length > maxMB * 1024 * 1024) {
    throw FormatException(l.fileTooLarge(l.number(maxMB)));
  }
  return length;
}
