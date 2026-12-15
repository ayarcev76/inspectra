/// Фотоматериал, прикреплённый к ответу на пункт чек-листа.
class InspectionPhoto {
  InspectionPhoto({
    required this.id,
    required this.answerId,
    required this.fileUrl,
    this.fileSize,
    this.mimeType,
    this.latitude,
    this.longitude,
    this.checksum,
    this.updatedAt,
    this.localPath,
  });

  final String id;
  final String answerId;
  final String fileUrl;
  final int? fileSize;
  final String? mimeType;
  final double? latitude;
  final double? longitude;
  final String? checksum;
  final DateTime? updatedAt;

  /// Локальный путь к файлу (для офлайн-режима, до загрузки на сервер).
  final String? localPath;

  factory InspectionPhoto.fromJson(Map<String, dynamic> json) =>
      InspectionPhoto(
        id: json['id'].toString(),
        answerId: (json['answer_id'] ?? '').toString(),
        fileUrl: (json['file_url'] ?? '').toString(),
        fileSize: (json['file_size'] as num?)?.toInt(),
        mimeType: json['mime_type']?.toString(),
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        checksum: json['checksum']?.toString(),
        updatedAt: json['updated_at'] != null
            ? DateTime.tryParse(json['updated_at'].toString())
            : null,
      );

  InspectionPhoto copyWith({String? localPath}) => InspectionPhoto(
        id: id,
        answerId: answerId,
        fileUrl: fileUrl,
        fileSize: fileSize,
        mimeType: mimeType,
        latitude: latitude,
        longitude: longitude,
        checksum: checksum,
        updatedAt: updatedAt,
        localPath: localPath ?? this.localPath,
      );
}
