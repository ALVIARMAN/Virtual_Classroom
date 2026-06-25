import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';

enum FilePreviewType { image, pdf, unsupported }

class ClassroomFileService {
  const ClassroomFileService();

  String resolveUrl(String fileUrl) {
    if (fileUrl.isEmpty) return fileUrl;
    if (fileUrl.startsWith('http://') || fileUrl.startsWith('https://')) {
      return fileUrl;
    }
    if (fileUrl.startsWith('/')) return '$apiHost$fileUrl';
    return '$apiHost/$fileUrl';
  }

  FilePreviewType previewTypeFor(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp')) {
      return FilePreviewType.image;
    }
    if (lower.endsWith('.pdf')) return FilePreviewType.pdf;
    return FilePreviewType.unsupported;
  }

  Future<Uint8List> downloadBytes(String fileUrl) async {
    final url = resolveUrl(fileUrl);
    final token = await DioClient.instance.getAccessToken();
    final response = await Dio().get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
          ...apiExtraHeaders,
        },
      ),
    );
    return Uint8List.fromList(response.data ?? []);
  }

  Future<void> openExternally(String fileUrl) async {
    final uri = Uri.parse(resolveUrl(fileUrl));
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not open file.');
    }
  }
}
