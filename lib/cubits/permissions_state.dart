import 'package:equatable/equatable.dart';
import 'dart:io';

class PermissionsState extends Equatable {
  final bool cameraAllowed;
  final bool locationAllowed;
  final bool photosAllowed;
  final bool backgroundLocationAllowed;
  final bool backgroundLocationEnabled;
  final bool permanentlyDenied;

  const PermissionsState({
    this.cameraAllowed = false,
    this.locationAllowed = false,
    this.photosAllowed = false,
    this.backgroundLocationAllowed = false,
    this.backgroundLocationEnabled = false,
    this.permanentlyDenied = false,
  });

  bool hasAllRequiredPermissions() {
    return cameraAllowed &&
        locationAllowed &&
        (Platform.isAndroid || photosAllowed);
  }

  PermissionsState copyWith({
    bool? cameraAllowed,
    bool? locationAllowed,
    bool? photosAllowed,
    bool? backgroundLocationAllowed,
    bool? backgroundLocationEnabled,
    bool? permanentlyDenied,
  }) {
    return PermissionsState(
      cameraAllowed: cameraAllowed ?? this.cameraAllowed,
      locationAllowed: locationAllowed ?? this.locationAllowed,
      photosAllowed: photosAllowed ?? this.photosAllowed,
      backgroundLocationAllowed:
          backgroundLocationAllowed ?? this.backgroundLocationAllowed,
      backgroundLocationEnabled:
          backgroundLocationEnabled ?? this.backgroundLocationEnabled,
      permanentlyDenied: permanentlyDenied ?? this.permanentlyDenied,
    );
  }

  @override
  List<Object?> get props => [
        cameraAllowed,
        locationAllowed,
        photosAllowed,
        backgroundLocationAllowed,
        backgroundLocationEnabled,
        permanentlyDenied,
      ];
}
