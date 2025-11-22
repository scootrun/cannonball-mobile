import 'dart:async';
import 'dart:io';
import 'package:authentication_repository/authentication_repository.dart';
import 'package:flutter_background_geolocation/flutter_background_geolocation.dart' as bg;
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:user_repository/user_repository.dart';
import 'package:scbr/core/constants/constants.dart';

class LocationService {
  LocationService({
    required this.authRepository,
  }) {
    _initialize();
  }

  final AuthenticationRepository authRepository;
  late SharedPreferences _prefs;
  StreamSubscription<bg.Location>? _locationSubscription;

  Future<void> _initialize() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      // No longer initializing BackgroundGeolocation here
    } catch (e, stackTrace) {
      await Sentry.captureException(
        e,
        stackTrace: stackTrace,
        hint: Hint.withMap({'message': 'Failed to initialize LocationService'}),
      );
    }
  }

  // Configuration constants
  static const int _desiredAccuracyInMeters = 50;
  static const int _locationTimeoutSeconds = 15;
  static const int _locationSamples = 2;

  /// Handles changes in authentication status and updates location tracking accordingly
  Future<void> handleAuthenticationChanged(
    AuthenticationStatus status,
    User? user, {
    required bool shouldStartTracking,
  }) async {
    try {
      if (status == AuthenticationStatus.authenticated && user != null) {
        await _configureAuthenticatedTracking(user);
        await enableBgLocation(user.userId);
      } else if (status == AuthenticationStatus.unauthenticated) {
        await disableBgLocation();
      }
    } catch (e, stackTrace) {
      await Sentry.captureException(
        e,
        stackTrace: stackTrace,
        hint: Hint.withMap({'message': 'Failed to handle authentication change'}),
      );
    }
  }

  /// Enables background location tracking for a specific user
  Future<bool> enableBgLocation(int userId) async {
    try {
      await startLocationPlugin(userId);

      // Clean up any existing subscription
      await _locationSubscription?.cancel();

      // Set up location tracking handlers
      bg.BackgroundGeolocation.onLocation((location) async {
        // Process location updates here
        // For now, we're just collecting the data via the config URL
      }, (error) async {
        await Sentry.captureException(
          error,
          hint: Hint.withMap({'message': 'Background location error'}),
        );
      });

      final user = await authRepository.getLoggedInUser();
      return user != null;
    } catch (e, stackTrace) {
      await Sentry.captureException(
        e,
        stackTrace: stackTrace,
        hint: Hint.withMap({'message': 'Failed to enable background location'}),
      );
      return false;
    }
  }

  /// Disables background location tracking
  Future<void> disableBgLocation() async {
    try {
      await _locationSubscription?.cancel();
      _locationSubscription = null;

      await bg.BackgroundGeolocation.setConfig(bg.Config(
        locationAuthorizationRequest: 'WhenInUse',
        debug: false,
      ));
      await bg.BackgroundGeolocation.stop();
      await bg.BackgroundGeolocation.removeGeofences();
    } catch (e, stackTrace) {
      await Sentry.captureException(
        e,
        stackTrace: stackTrace,
        hint: Hint.withMap({'message': 'Failed to disable background location'}),
      );
    }
  }

  /// Gets the current location
  Future<bg.Location> getLocation({bool persist = false}) {
    return bg.BackgroundGeolocation.getCurrentPosition(
      persist: persist,
      desiredAccuracy: _desiredAccuracyInMeters,
      timeout: _locationTimeoutSeconds,
      samples: _locationSamples,
    );
  }

  /// Starts the location tracking plugin for a specific user
  Future<void> startLocationPlugin(int userId) async {
    final config = bg.Config(
      debug: _prefs.getBool(AppConstants.bgDebugMode) ?? false,
      locationAuthorizationRequest: 'Always',
      headers: _defaultHeaders,
    );

    final state = await bg.BackgroundGeolocation.setConfig(config);
    if (!state.enabled) {
      await bg.BackgroundGeolocation.start();
    }
  }

  /// Default headers for API requests
  Map<String, String> get _defaultHeaders => {
        HttpHeaders.contentTypeHeader: 'application/json',
        HttpHeaders.acceptHeader: 'application/json',
      };

  /// Configures tracking for an authenticated user
  Future<void> _configureAuthenticatedTracking(User user) async {
    await bg.BackgroundGeolocation.setConfig(
      bg.Config(
        headers: {
          ..._defaultHeaders,
          HttpHeaders.authorizationHeader: user.authHeader,
        },
      ),
    );
  }

  /// Cleanup resources when the service is disposed
  Future<void> dispose() async {
    await _locationSubscription?.cancel();
    _locationSubscription = null;
  }
}
