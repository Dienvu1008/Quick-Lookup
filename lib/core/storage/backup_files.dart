import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Where backup files are written to and read from: the system's save and
/// open dialogs (Storage Access Framework on Android). Replaced in tests.
abstract interface class BackupFiles {
  /// Lets the user save [bytes] as [fileName]; false when cancelled.
  Future<bool> save(String fileName, Uint8List bytes);

  /// Lets the user choose a backup file; null when cancelled.
  Future<Uint8List?> open();
}

final class PickerBackupFiles implements BackupFiles {
  const PickerBackupFiles();

  @override
  Future<bool> save(String fileName, Uint8List bytes) async =>
      await FilePicker.saveFile(fileName: fileName, bytes: bytes) != null;

  @override
  Future<Uint8List?> open() async {
    final file = await FilePicker.pickFile();
    return file?.readAsBytes();
  }
}
