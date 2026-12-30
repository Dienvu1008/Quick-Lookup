import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Where images for text recognition come from: the system's open dialog.
/// The file is read into memory; the app keeps no copy. Replaced in tests.
abstract interface class ImageFiles {
  /// Lets the user choose an image; null when cancelled.
  Future<Uint8List?> pickImage();
}

final class PickerImageFiles implements ImageFiles {
  const PickerImageFiles();

  @override
  Future<Uint8List?> pickImage() async {
    final file = await FilePicker.pickFile(type: FileType.image);
    return file?.readAsBytes();
  }
}
