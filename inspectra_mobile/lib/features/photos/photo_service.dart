import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Координаты, полученные на момент съёмки.
class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);
  final double? latitude;
  final double? longitude;
}

/// Результат захвата фото: локальный файл и метаданные съёмки.
class CapturedPhoto {
  const CapturedPhoto({
    required this.file,
    required this.time,
    this.latitude,
    this.longitude,
  });

  final File file;
  final DateTime time;
  final double? latitude;
  final double? longitude;
}

/// Сервис захвата фото и нанесения штампа (дата, время, координаты).
class PhotoService {
  PhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Захватить фото (камера/галерея), добавить штамп и вернуть файл с метаданными.
  Future<CapturedPhoto?> capture({required ImageSource source}) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1920,
    );
    if (picked == null) return null;

    final geo = await currentLocation();
    final time = DateTime.now();
    final file = await stamp(
      file: File(picked.path),
      time: time,
      latitude: geo.latitude,
      longitude: geo.longitude,
    );
    return CapturedPhoto(
      file: file,
      time: time,
      latitude: geo.latitude,
      longitude: geo.longitude,
    );
  }

  /// Получить текущую геопозицию (или null-координаты при отказе/ошибке).
  Future<GeoPoint> currentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const GeoPoint(null, null);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const GeoPoint(null, null);
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return GeoPoint(position.latitude, position.longitude);
    } catch (_) {
      return const GeoPoint(null, null);
    }
  }

  /// Нанести на изображение штамп: дата, время, координаты.
  Future<File> stamp({
    required File file,
    required DateTime time,
    double? latitude,
    double? longitude,
  }) async {
    final bytes = await file.readAsBytes();
    var image = img.decodeImage(bytes);
    if (image == null) return file;

    // Учитываем EXIF-ориентацию.
    image = img.bakeOrientation(image);

    final dateLine = DateFormat('dd.MM.yyyy HH:mm:ss').format(time);
    final geoLine = (latitude != null && longitude != null)
        ? 'Координаты: ${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}'
        : 'Координаты: недоступны';

    final font = img.arial24;
    final barHeight = 76;
    final yTop = image.height - barHeight;

    img.fillRect(
      image,
      x1: 0,
      y1: yTop,
      x2: image.width,
      y2: image.height,
      color: img.ColorRgba8(0, 0, 0, 160),
    );
    img.drawString(
      image,
      dateLine,
      font: font,
      x: 12,
      y: yTop + 10,
      color: img.ColorRgb8(255, 255, 255),
    );
    img.drawString(
      image,
      geoLine,
      font: font,
      x: 12,
      y: yTop + 42,
      color: img.ColorRgb8(255, 255, 255),
    );

    final dir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(dir.path, 'photos'));
    if (!photosDir.existsSync()) photosDir.createSync(recursive: true);
    final outPath =
        p.join(photosDir.path, 'stamped_${time.millisecondsSinceEpoch}.jpg');
    final out = File(outPath);
    await out.writeAsBytes(img.encodeJpg(image, quality: 88));
    return out;
  }
}
