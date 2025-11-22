import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_background_geolocation/flutter_background_geolocation.dart' as bg;
import 'permissions_state.dart';

class PermissionsCubit extends Cubit<PermissionsState> {
  PermissionsCubit() : super(const PermissionsState()) {
    // Initialize permissions immediately in constructor
    _initializeAllPermissions();

    // Listen for BG state changes
    bg.BackgroundGeolocation.onProviderChange((event) async {
      await _syncPermissionStates(event.enabled);
    });
  }

  Future<void> _initializeAllPermissions() async {
    // Get initial permission states
    final cameraStatus = await Permission.camera.status;
    final locationStatus = await Permission.locationWhenInUse.status;
    final photosStatus = await Permission.photos.status;
    final locationAlwaysStatus = await Permission.locationAlways.status;
    final bgState = await bg.BackgroundGeolocation.state;

    // Emit initial state with all current permissions
    emit(PermissionsState(
      cameraAllowed: cameraStatus.isGranted,
      locationAllowed: locationStatus.isGranted,
      photosAllowed: photosStatus.isGranted || Platform.isAndroid,
      backgroundLocationAllowed: locationAlwaysStatus.isGranted,
      backgroundLocationEnabled: bgState.enabled && locationAlwaysStatus.isGranted,
      permanentlyDenied: state.permanentlyDenied,
    ));
  }

  Future<void> _syncPermissionStates(bool bgEnabled) async {
    final locationAlwaysStatus = await Permission.locationAlways.status;
    final isAlwaysGranted = locationAlwaysStatus.isGranted;

    // If Always permission is revoked, ensure BG service is stopped
    if (!isAlwaysGranted && bgEnabled) {
      await bg.BackgroundGeolocation.stop();
      bgEnabled = false;
    }

    emit(state.copyWith(
      backgroundLocationAllowed: isAlwaysGranted,
      backgroundLocationEnabled: bgEnabled && isAlwaysGranted,
    ));
  }

  Future<void> verifyPermissions() async {
    final bgState = await bg.BackgroundGeolocation.state;
    await _syncPermissionStates(bgState.enabled);

    emit(state.copyWith(
      cameraAllowed: await Permission.camera.isGranted,
      locationAllowed: await Permission.locationWhenInUse.isGranted,
      photosAllowed: await Permission.photos.isGranted || Platform.isAndroid,
    ));
  }

  // For toggle in settings
  Future<void> updateBackgroundLocationEnabled(bool enabled) async {
    try {
      if (enabled) {
        final locationAlwaysStatus = await Permission.locationAlways.status;
        if (!locationAlwaysStatus.isGranted) {
          emit(state.copyWith(
            backgroundLocationAllowed: false,
            backgroundLocationEnabled: false,
          ));
          return;
        }
        await bg.BackgroundGeolocation.start();
      } else {
        await bg.BackgroundGeolocation.stop();
      }
      await _syncPermissionStates(enabled);
    } catch (e) {
      // Handle error
      await _syncPermissionStates(false);
    }
  }

  Future<void> updateBackgroundLocationAllowed(bool allowed) async {
    if (!allowed) {
      // If permission is revoked, ensure BG service is stopped
      await bg.BackgroundGeolocation.stop();
      await _syncPermissionStates(false);
    } else {
      final bgState = await bg.BackgroundGeolocation.state;
      await _syncPermissionStates(bgState.enabled);
    }
  }

  Future<void> checkPermissions() async {
    final bgState = await bg.BackgroundGeolocation.state;
    await _syncPermissionStates(bgState.enabled);
  }

  Future<void> initializePermissions() async {
    await verifyPermissions();
    await checkPermissions();
  }

  Future<bool> requestPhotosPermission() async {
    if (Platform.isAndroid) return true;
    final status = await Permission.photos.request();
    final isGranted = status == PermissionStatus.granted || status == PermissionStatus.limited;

    emit(state.copyWith(photosAllowed: isGranted));
    return isGranted;
  }

  Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.request();
    final isGranted = status == PermissionStatus.granted;

    emit(state.copyWith(cameraAllowed: isGranted));
    return isGranted;
  }

  Future<bool> requestLocationPermission() async {
    final status = await Permission.locationWhenInUse.request();
    final isGranted = status == PermissionStatus.granted || status == PermissionStatus.limited;

    emit(state.copyWith(locationAllowed: isGranted));
    return isGranted;
  }

  void updatePermissions({
    required bool cameraAllowed,
    required bool locationAllowed,
    required bool photosAllowed,
    required bool backgroundLocationAllowed,
    required bool backgroundLocationEnabled,
    required bool permanentlyDenied,
  }) {
    emit(PermissionsState(
      cameraAllowed: cameraAllowed,
      locationAllowed: locationAllowed,
      photosAllowed: photosAllowed,
      backgroundLocationAllowed: backgroundLocationAllowed,
      backgroundLocationEnabled: backgroundLocationEnabled,
      permanentlyDenied: permanentlyDenied,
    ));
  }
}
