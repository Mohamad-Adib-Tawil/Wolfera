import 'dart:io' show File;
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:wolfera/services/supabase_service.dart';

class SupabaseStorageHelper {
  static Future<String> uploadFile(dynamic file, String storagePath) async {
    final Uint8List bytes;
    if (file is XFile) {
      bytes = await file.readAsBytes();
    } else if (file is File) {
      bytes = await file.readAsBytes();
    } else if (file is Uint8List) {
      bytes = file;
    } else {
      throw ArgumentError('Unsupported file type: ${file.runtimeType}');
    }

    await SupabaseService.client.storage
        .from('uploads')
        .uploadBinary(storagePath, bytes);

    final publicUrl = SupabaseService.client.storage
        .from('uploads')
        .getPublicUrl(storagePath);

    return publicUrl;
  }

  static Future<void> deleteFile(String storagePath) async {
    await SupabaseService.client.storage
        .from('uploads')
        .remove([storagePath]);
  }
}
