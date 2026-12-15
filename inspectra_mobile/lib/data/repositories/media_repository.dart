import '../models/photo.dart';
import '../remote/media_api.dart';

/// Загрузка и получение фотоматериалов.
class MediaRepository {
  MediaRepository({required MediaApi api}) : _api = api;

  final MediaApi _api;

  Future<InspectionPhoto> upload({
    required String answerId,
    required String filePath,
    String? fileName,
    String? mimeType,
    double? latitude,
    double? longitude,
  }) {
    return _api.uploadPhoto(
      answerId: answerId,
      filePath: filePath,
      fileName: fileName,
      mimeType: mimeType,
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<List<InspectionPhoto>> photosOf(String answerId) =>
      _api.getAnswerPhotos(answerId);

  Future<void> delete(String photoId) => _api.deletePhoto(photoId);

  Future<List<int>> download(String photoId) => _api.downloadPhoto(photoId);

  String contentUrl(String photoId) => _api.contentUrl(photoId);
}
