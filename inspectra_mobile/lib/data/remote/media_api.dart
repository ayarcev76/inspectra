import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../models/photo.dart';

/// Эндпоинты медиа (`/media`): загрузка/список/удаление фото.
class MediaApi {
  MediaApi(this._client);

  final ApiClient _client;

  /// Загрузить фото к ответу (multipart/form-data).
  ///
  /// `latitude`/`longitude` передаются дополнительными полями формы
  /// (обрабатываются расширенным backend-эндпоинтом).
  Future<InspectionPhoto> uploadPhoto({
    required String answerId,
    required String filePath,
    String? fileName,
    String? mimeType,
    double? latitude,
    double? longitude,
  }) async {
    final form = FormData.fromMap({
      'answer_id': answerId,
      'file': await MultipartFile.fromFile(
        filePath,
        filename: fileName ?? filePath.split(RegExp(r'[/\\]')).last,
        contentType: mimeType != null
            ? DioMediaType.parse(mimeType)
            : null,
      ),
      if (latitude != null) 'latitude': latitude.toString(),
      if (longitude != null) 'longitude': longitude.toString(),
    });

    final response = await _client.send(() => _client.dio.post(
          '/media/upload',
          data: form,
        ));
    return InspectionPhoto.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<List<InspectionPhoto>> getAnswerPhotos(String answerId) async {
    final response = await _client.send(
        () => _client.dio.get('/media/answer/$answerId/photos'));
    final data = response.data;
    final list = data is List ? data : (data['items'] as List? ?? const []);
    return list
        .map((e) => InspectionPhoto.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> deletePhoto(String photoId) async {
    await _client.send(() => _client.dio.delete('/media/$photoId'));
  }

  /// Скачать содержимое фото (через backend-proxy с JWT).
  Future<List<int>> downloadPhoto(String photoId) async {
    final response = await _client.send(() => _client.dio.get(
          '/media/$photoId/content',
          options: Options(responseType: ResponseType.bytes),
        ));
    final data = response.data;
    if (data is List<int>) return data;
    if (data is List) return data.cast<int>();
    return const [];
  }

  /// Прямая ссылка на содержимое фото (через backend-proxy с JWT).
  String contentUrl(String photoId) =>
      '${_client.dio.options.baseUrl}/media/$photoId/content';
}
