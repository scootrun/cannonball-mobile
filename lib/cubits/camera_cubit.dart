import 'dart:io';
import 'package:authentication_repository/authentication_repository.dart';
import 'package:camera/camera.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image/image.dart' as img;
import 'package:permission_handler/permission_handler.dart';
import 'package:photo_repository/photo_repository.dart';
import 'package:scbr/core/constants/constants.dart';
import 'package:scbr/services/location_service.dart';
import 'package:user_repository/user_repository.dart';
import 'package:saver_gallery/saver_gallery.dart';

part 'camera_state.dart';

class CameraCubit extends Cubit<CameraState> {
  CameraCubit({
    required this.permission,
    required this.cameras,
    required this.photoRepository,
    required AuthenticationRepository userRepo,
    required this.locationService,
  })  : _authRepo = userRepo,
        super(PreviewState());

  final Permission permission;
  final List<CameraDescription> cameras;
  final LocationService locationService;
  final AuthenticationRepository _authRepo;
  final PhotoRepository photoRepository;

  Future<void> processImage(
    XFile image,
    User? user,
    DeviceOrientation or,
    CameraLensDirection dir,
    String type,
  ) async {
    try {
      emit(const CameraPictureProcessing());

      final status = await Permission.camera.status.timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw Exception('Permission check timed out'),
      );

      if (!status.isGranted) {
        emit(const CameraPermissionDenied());
        return;
      }

      final loc = await locationService.getLocation();
      final uid = user != null ? '#${user.riderNumber} ${user.riderName}' : '';

      final annotatedImage = await _processAndAnnotateImage(
        image: image,
        location: loc,
        userId: uid,
        orientation: or,
        direction: dir,
      );

      await _saveAndCleanup(annotatedImage, image);

      final checkin = await _createAndSaveCheckin(
        path: annotatedImage.path,
        location: loc,
        type: type,
        userId: user?.userId ?? 0,
      );

      emit(CameraPictureTaken(
        imagePath: annotatedImage.path,
        lat: loc.coords.latitude,
        lng: loc.coords.longitude,
      ));

      await _attemptUpload(checkin, user);
    } catch (e) {
      emit(PreviewState());
    }
  }

  static String _formatTimestamp(DateTime time) {
    final local = time.toLocal();
    return '${local.year}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')} '
        '${local.timeZoneName}';
  }

  static String _formatUTCTimestamp(DateTime time) {
    final utc = time;
    return '${utc.year}-'
        '${utc.month.toString().padLeft(2, '0')}-'
        '${utc.day.toString().padLeft(2, '0')} '
        '${utc.hour.toString().padLeft(2, '0')}:'
        '${utc.minute.toString().padLeft(2, '0')} '
        '${utc.timeZoneName}';
  }

  Future<File> _processAndAnnotateImage({
    required XFile image,
    required dynamic location,
    required String userId,
    required DeviceOrientation orientation,
    required CameraLensDirection direction,
  }) async {
    return compute(_annotateImage, {
      'image': image,
      'location': location,
      'userId': userId,
      'orientation': orientation,
      'direction': direction,
    });
  }

  static Future<File> _annotateImage(Map<String, dynamic> params) async {
    final image = params['image'] as XFile;
    final location = params['location'];
    final userId = params['userId'] as String;
    final orientation = params['orientation'] as DeviceOrientation;
    final direction = params['direction'] as CameraLensDirection;

    try {
      final bytes = await image.readAsBytes();
      final thumbnail = img.decodeImage(bytes);

      if (thumbnail == null) {
        throw Exception('Failed to decode image');
      }

      var processedImage = thumbnail;

      processedImage = _rotateImage(processedImage, orientation, direction);

      _addInfoOverlay(processedImage, userId, location);

      try {
        final annotatedPath = image.path.replaceAll(".jpg", ".annotated.jpg");
        final file = File(annotatedPath);
        final jpgBytes = img.encodeJpg(processedImage);
        await file.writeAsBytes(jpgBytes);
        return file;
      } catch (e) {
        throw Exception('Failed to save annotated image: $e');
      }
    } catch (e) {
      return File(image.path);
    }
  }

  static img.Image _rotateImage(
    img.Image thumbnail,
    DeviceOrientation orientation,
    CameraLensDirection direction,
  ) {
    try {
      switch (orientation) {
        case DeviceOrientation.landscapeLeft:
          return img.copyRotate(
            thumbnail,
            angle: direction == CameraLensDirection.back ? -90 : 90,
          );
        case DeviceOrientation.landscapeRight:
          return img.copyRotate(
            thumbnail,
            angle: direction == CameraLensDirection.back ? 90 : -90,
          );
        default:
          return thumbnail;
      }
    } catch (e) {
      return thumbnail;
    }
  }

  static void _addInfoOverlay(
    img.Image thumbnail,
    String userId,
    dynamic location,
  ) {
    final height = thumbnail.height;
    final width = thumbnail.width;

    if (location == null || location.coords == null || location.timestamp == null) {
      throw Exception('Invalid location data');
    }

    if (height > 100) {
      img.fillRect(
        thumbnail,
        x1: 0,
        y1: height - 100,
        x2: width,
        y2: height,
        color: img.ColorFloat16.rgba(0, 0, 0, 0.75),
      );

      if (userId.isNotEmpty) {
        img.drawString(
          thumbnail,
          userId,
          font: img.arial48,
          x: 10,
          y: height - 90,
        );
      }

      final coordsText = '${location.coords.latitude.toStringAsFixed(4)}, '
          '${location.coords.longitude.toStringAsFixed(4)}';
      img.drawString(
        thumbnail,
        coordsText,
        font: img.arial24,
        x: 10,
        y: height - 40,
      );

      final timestamp = DateTime.parse(location.timestamp);

      final timeString = _formatTimestamp(timestamp);
      img.drawString(
        thumbnail,
        timeString,
        font: img.arial24,
        x: width - 5,
        y: height - 40,
        rightJustify: true,
      );

      final utcTimeString = _formatUTCTimestamp(timestamp);

      img.drawString(
        thumbnail,
        utcTimeString,
        font: img.arial24,
        x: width - 5,
        y: height - 90,
        rightJustify: true,
      );
    }
  }

  Future<PhotoCheckin> _createAndSaveCheckin({
    required String path,
    required dynamic location,
    required String type,
    required int userId,
  }) async {
    final checkin = PhotoCheckin(
      path: path,
      latitude: location.coords.latitude,
      longitude: location.coords.longitude,
      timestamp: DateTime.now(),
      type: type,
    );

    final photoId = await photoRepository.savePhoto(checkin, userId);

    return PhotoCheckin(
      id: photoId,
      path: path,
      latitude: checkin.latitude,
      longitude: checkin.longitude,
      timestamp: checkin.timestamp,
      type: type,
    );
  }

  Future<void> _attemptUpload(PhotoCheckin checkin, User? user) async {
    if (user == null) return;

    final hasConnection = await Connectivity().checkConnectivity();
    if (!hasConnection.contains(ConnectivityResult.none)) {
      photoRepository.listener.add(PhotoDTO(
        checkin,
        user.authHeader,
        user.userId,
        checkin.type,
      ));
    }
  }

  Future<void> tryBackgroundUpload() async {
    final user = await _authRepo.getLoggedInUser();
    if (user != null) {
      await photoRepository.uploadPending(
        user.authHeader,
        user.userId,
      );
    }
  }

  static Future<File> generateImageThumb(
    XFile image,
    double lat,
    double lng,
    String ts,
    String uid,
    DeviceOrientation or,
    CameraLensDirection dir,
  ) async {
    try {
      final thumb = await compute((XFile image) async {
        final bytes = await image.readAsBytes();
        var thumbnail = img.decodeImage(bytes);

        if (thumbnail == null) {
          throw Exception('Failed to decode image');
        }

        switch (or) {
          case DeviceOrientation.landscapeLeft:
            thumbnail = img.copyRotate(
              thumbnail,
              angle: dir == CameraLensDirection.back ? -90 : 90,
            );
            break;
          case DeviceOrientation.landscapeRight:
            thumbnail = img.copyRotate(
              thumbnail,
              angle: dir == CameraLensDirection.back ? 90 : -90,
            );
            break;
          default:
            break;
        }

        final height = thumbnail.height;
        final width = thumbnail.width;

        img.fillRect(
          thumbnail,
          x1: 0,
          y1: height - 100,
          x2: width,
          y2: height,
          color: img.ColorFloat16.rgba(0, 0, 0, 0.75),
        );

        if (uid.isNotEmpty) {
          img.drawString(
            thumbnail,
            uid,
            font: img.arial24,
            x: 10,
            y: height - 80,
            color: img.ColorFloat16.rgb(255, 255, 255),
          );
        }

        img.drawString(
          thumbnail,
          '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
          font: img.arial24,
          x: 10,
          y: height - 40,
        );

        final timestamp = DateTime.parse(ts);
        final formatted = _formatTimestamp(timestamp);
        img.drawString(
          thumbnail,
          formatted,
          font: img.arial24,
          x: width - 5,
          y: height - 40,
          rightJustify: true,
        );

        final utcFormatted = _formatUTCTimestamp(timestamp);

        img.drawString(
          thumbnail,
          utcFormatted,
          font: img.arial24,
          x: width - 5,
          y: height - 80,
          rightJustify: true,
        );

        final annotatedPath = image.path.replaceAll(".jpg", ".annotated.jpg");
        final file = File(annotatedPath);
        await file.writeAsBytes(img.encodeJpg(thumbnail));
        return file;
      }, image);

      return thumb;
    } catch (e, stackTrace) {
      debugPrint('Thumbnail generation error: $e\n$stackTrace');
      return File(image.path); // Return original file on error
    }
  }

  Future<void> _saveAndCleanup(File annotatedImage, XFile originalImage) async {
    try {
      final result = await SaverGallery.saveFile(
        filePath: annotatedImage.path,
        fileName: annotatedImage.path.split('/').last,
        androidRelativePath: "Pictures/${AppConstants.photoAlbum}",
        skipIfExists: false,
      );

      if (!result.isSuccess) {
        emit(const CameraGalleryPermissionDenied());
      }

      // Continue with cleanup regardless of gallery permission
      await File(originalImage.path).delete();
    } catch (e) {
      debugPrint('Error saving to gallery: $e');
      // Continue even if gallery save fails
      await File(originalImage.path).delete();
    }
  }
}
