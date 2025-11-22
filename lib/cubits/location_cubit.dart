import 'dart:async';

import 'package:authentication_repository/authentication_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:scbr/core/constants/constants.dart';
import 'package:scbr/services/location_service.dart';

part 'location_state.dart';

class LocationCubit extends Cubit<LocationState> {
  LocationCubit({
    required AuthenticationRepository authenticationRepository,
    required SharedPreferences sharedPreferences,
    required LocationService locationService,
  })  : _authRepo = authenticationRepository,
        _prefs = sharedPreferences,
        _locationService = locationService,
        super(LocationStateInitial()) {
    _init();
  }

  final AuthenticationRepository _authRepo;
  final SharedPreferences _prefs;
  final LocationService _locationService;

  void _init() async {
    if (isBgEnabled()) {
      emit(BackgroundRefreshEnabled());
      final user = await _authRepo.getLoggedInUser();
      if (user != null) {
        await _locationService.startLocationPlugin(user.userId);
      }
    }
  }

  bool isBgEnabled() => _prefs.getBool(AppConstants.bgLocationKey) ?? false;

  Future<void> requestForegroundLocation() async {
    emit(LocationStateRequested());

    try {
      await _locationService.getLocation(persist: true).then((value) {
        Timer(
          const Duration(milliseconds: 200),
          () =>
              emit(const LocationStateUploaded('Location Successfully Shared')),
        );
        return value;
      });
    } catch (e) {
      emit(const LocationStateError('Location Services Disabled'));
    }
  }

  Future<void> updateBackgroundLocation(bool enabled) async {
    if (enabled) {
      final permissionStatus = await _requestLocationPermission();
      if (!permissionStatus) {
        emit(BackgroundRefreshNotAllowed());
        return;
      }
    }

    final user = await _authRepo.getLoggedInUser();
    if (user == null) return;

    await _prefs.setBool(AppConstants.bgLocationKey, enabled);

    if (enabled) {
      await _locationService.startLocationPlugin(user.userId);
      emit(BackgroundRefreshEnabled());
    } else {
      await _locationService.disableBgLocation();
      emit(BackgroundRefreshDisabled());
    }
  }

  // Renamed from onBackgroundLocationChanged to match settings_screen usage
  Future<void> onBackgroundLocationChanged(bool enabled) =>
      updateBackgroundLocation(enabled);

  Future<bool> _requestLocationPermission() async {
    final permission = await Permission.locationAlways.request();
    if (permission == PermissionStatus.permanentlyDenied) {
      return false;
    }
    return permission == PermissionStatus.granted;
  }
}
