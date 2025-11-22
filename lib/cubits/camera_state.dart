part of 'camera_cubit.dart';

class CameraState extends Equatable {
  const CameraState();

  @override
  List<Object> get props => [];
}

class PreviewState extends CameraState {}

class CameraPermissionRequested extends CameraState {
  const CameraPermissionRequested();
}

class CameraPermissionDenied extends CameraState {
  const CameraPermissionDenied();
}

class CameraPictureRequested extends CameraState {
  const CameraPictureRequested();
}

class CameraPictureProcessing extends CameraState {
  const CameraPictureProcessing();
}

class CameraPictureTaken extends CameraState {
  final String imagePath;
  final double lat;
  final double lng;

  const CameraPictureTaken({
    required this.imagePath,
    required this.lat,
    required this.lng,
  });

  @override
  List<Object> get props => [imagePath, lat, lng];
}

class CameraGalleryPermissionDenied extends CameraState {
  const CameraGalleryPermissionDenied();
}
