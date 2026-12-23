import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class ProcessedStudentPhoto {
  const ProcessedStudentPhoto({
    required this.bytes,
    required this.savedPath,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final String savedPath;
  final int width;
  final int height;
}

/// Captures student photographs from Camera or Gallery and automatically
/// resizes + compresses them so admission PDFs remain sharp and lightweight.
class ImageService {
  ImageService._();

  static final ImagePicker _picker = ImagePicker();

  static Future<XFile?> pickFromCamera() async {
    return _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
      imageQuality: 90,
      maxWidth: 1600,
      maxHeight: 1600,
    );
  }

  static Future<XFile?> pickFromGallery() async {
    return _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
      maxWidth: 1600,
      maxHeight: 1600,
    );
  }

  /// Corrects EXIF orientation, resizes to fit within 600x750px (passport ratio friendly),
  /// compresses to JPEG quality 82, and writes a persistent copy inside app storage.
  static Future<ProcessedStudentPhoto> processAndSave(
    Uint8List rawBytes, {
    required String fileTag,
  }) async {
    final decoded = img.decodeImage(rawBytes);
    Uint8List outputBytes;
    int width = 0;
    int height = 0;

    if (decoded != null) {
      final oriented = img.bakeOrientation(decoded);
      img.Image resized = oriented;
      const maxWidth = 600;
      const maxHeight = 750;
      if (oriented.width > maxWidth || oriented.height > maxHeight) {
        if (oriented.width / maxWidth >= oriented.height / maxHeight) {
          resized = img.copyResize(oriented, width: maxWidth);
        } else {
          resized = img.copyResize(oriented, height: maxHeight);
        }
      }
      width = resized.width;
      height = resized.height;
      outputBytes = Uint8List.fromList(img.encodeJpg(resized, quality: 82));
    } else {
      outputBytes = rawBytes;
    }

    final dir = await getApplicationDocumentsDirectory();
    final photoDir = Directory('${dir.path}/student_photos');
    if (!await photoDir.exists()) {
      await photoDir.create(recursive: true);
    }
    final safeTag = fileTag.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File('${photoDir.path}/$safeTag.jpg');
    await file.writeAsBytes(outputBytes, flush: true);

    return ProcessedStudentPhoto(
      bytes: outputBytes,
      savedPath: file.path,
      width: width,
      height: height,
    );
  }
}
