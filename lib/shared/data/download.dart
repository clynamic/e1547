import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:media_scanner/media_scanner.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart';
import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';

/// A utility class for downloading files to the device.
abstract final class FileDownloader {
  /// Allows the user to pick a directory for downloading files.
  static Future<String?> pickDirectory({String? initial}) async {
    if (Platform.isAndroid) {
      if (initial?.contains('/storage/emulated/') ?? false) {
        initial = null;
      }

      final dir = await SafUtil().pickDirectory(
        initialUri: initial,
        writePermission: true,
        persistablePermission: true,
      );
      return dir?.uri;
    } else {
      return FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Choose a folder',
        initialDirectory: initial,
      );
    }
  }

  static Future<bool> prepareDirectory({
    required String? directory,
    required void Function(String dir) onDirectoryChanged,
  }) async {
    if (Platform.isIOS) return true;
    final String? resolved = await _resolveDirectory(directory);
    if (resolved == null) return false;
    onDirectoryChanged(resolved);
    return true;
  }

  static Future<String?> _resolveDirectory(String? directory) async {
    if (Platform.isAndroid) {
      if (directory?.contains('/storage/emulated/') ?? false) {
        directory = null;
      }
      if (directory != null &&
          await SafUtil().hasPersistedPermission(directory, checkWrite: true)) {
        return directory;
      }
      return pickDirectory(initial: directory);
    }
    return directory ?? await pickDirectory();
  }

  static String displayPath(String directory) {
    final Uri? uri = Uri.tryParse(directory);
    if (uri == null || uri.scheme != 'content') return directory;
    final List<String> segments = uri.pathSegments;
    final int document = segments.lastIndexOf('document');
    final int at = document >= 0 ? document : segments.indexOf('tree');
    if (at < 0 || at + 1 >= segments.length) return directory;
    final String id = segments[at + 1];
    final int colon = id.indexOf(':');
    if (colon < 0) return id;
    final String volume = id.substring(0, colon);
    final String path = id.substring(colon + 1);
    if (volume == 'primary') return path.isEmpty ? 'Internal storage' : path;
    if (volume == 'raw') return path;
    return path.isEmpty ? volume : '$volume/$path';
  }

  static bool _isPictures(String directory) =>
      basename(displayPath(directory)) == 'Pictures';

  /// Releases permissions to a previously selected directory.
  static Future<void> forgetDirectory(String? directory) async {
    if (Platform.isAndroid && directory != null) {
      // TODO: not implemented, see https://github.com/flutter-cavalry/saf_util/issues/6
      // await SafUtil().releasePersistableUriPermission(directory);
    }
  }

  /// Downloads a file to the specified directory.
  /// The user may choose a directory, if the parameter `directory` is null or the app does not have permission to write to the specified directory.
  ///
  /// Not supported on iOS.
  static Future<void> downloadFile({
    required File file,
    required String? directory,
    String? folderName,
    String? fileName,
    void Function(String dir)? onDirectoryChanged,
  }) async {
    final String name = (fileName ?? basename(file.path)).replaceAll(
      RegExp(r'[\\/:*?"<>|\x00-\x1F]'),
      '_',
    );
    try {
      if (Platform.isIOS) {
        throw UnsupportedError(
          'Generic file downloading is not supported on iOS',
        );
      } else if (Platform.isAndroid) {
        String target = await _throwOnNull(
          _resolveDirectory(directory),
          'No directory was selected.',
        );

        if (folderName != null && _isPictures(target)) {
          try {
            final targetDir = await SafUtil().mkdirp(target, [folderName]);
            target = targetDir.uri;
          } on Exception {
            // can't create app specific sub-folder.
          }
        }

        onDirectoryChanged?.call(target);
        final safStream = SafStream();
        final mimeType = lookupMimeType(name) ?? 'application/octet-stream';
        await safStream.pasteLocalFile(
          file.path,
          target,
          name,
          mimeType,
          overwrite: true,
        );
        // This should probably only happen in [downloadImage].
        await MediaScanner.loadMedia(path: target);
      } else {
        String directoryPath = await _throwOnNull(
          _resolveDirectory(directory),
          'No directory was selected.',
        );

        onDirectoryChanged?.call(directoryPath);

        if (folderName != null && _isPictures(directoryPath)) {
          directoryPath = join(directoryPath, folderName);
        }

        final targetDir = Directory(directoryPath);
        if (!targetDir.existsSync()) {
          await targetDir.create(recursive: true);
        }

        final targetFile = File(join(directoryPath, name));
        await targetFile.writeAsBytes(await file.readAsBytes());
      }
    } on Exception catch (e) {
      throw FileDownloadException.from(e);
    }
  }

  /// Downloads an image file to the device's gallery or a specified directory.
  static Future<void> downloadImage({
    required File file,
    required String? directory,
    String? folderName,
    String? fileName,
    void Function(String dir)? onDirectoryChanged,
  }) async {
    if (Platform.isIOS) {
      final result = await ImageGallerySaverPlus.saveFile(
        file.path,
        creationDate: DateTime.now(),
      );
      switch (result) {
        case {'isSuccess': true}:
          return;
        case {'errorMessage': final String message}:
          throw FileDownloadException(message);
        default:
          throw FileDownloadException('Saving to Photos failed');
      }
    } else {
      await downloadFile(
        file: file,
        directory: directory,
        folderName: folderName,
        fileName: fileName,
        onDirectoryChanged: onDirectoryChanged,
      );
    }
  }

  static Future<T> _throwOnNull<T>(FutureOr<T?> future, String message) async {
    T? result = await future;
    if (result == null) {
      throw FileDownloadException(message);
    }
    return result;
  }
}

class FileDownloadException implements Exception {
  FileDownloadException(this.message) : inner = null;

  FileDownloadException.from(Object this.inner) : message = null;

  final String? message;
  final Object? inner;

  @override
  String toString() {
    if (message != null) {
      return '$runtimeType: $message';
    }
    if (inner != null) {
      if (inner is FileDownloadException) {
        return inner.toString();
      }
      return '$runtimeType: $inner';
    }
    return '$runtimeType: unknown cause!';
  }
}
