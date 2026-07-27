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
    String resolved = fileUrl;
    if (!fileUrl.startsWith('http://') && !fileUrl.startsWith('https://')) {
      if (fileUrl.startsWith('/')) {
        resolved = '$apiHost$fileUrl';
      } else {
        resolved = '$apiHost/$fileUrl';
      }
    }

    // Force https for ngrok to avoid preflight redirects on web
    if (resolved.contains('ngrok-free.dev') && resolved.startsWith('http://')) {
      resolved = resolved.replaceFirst('http://', 'https://');
    }
    return resolved;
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
    final response = await Dio().get<dynamic>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
          ...apiExtraHeaders,
        },
      ),
    );

    if (response.data is Uint8List) {
      return response.data as Uint8List;
    }
    
    if (response.data is List<int>) {
      return Uint8List.fromList(response.data as List<int>);
    }

    throw Exception('Unexpected response type: ${response.data.runtimeType}');
  }

  Future<void> openExternally(String fileUrl) async {
    final uri = Uri.parse(resolveUrl(fileUrl));
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not open file.');
    }
  }
}
