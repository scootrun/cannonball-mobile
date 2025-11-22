import 'package:authentication_repository/authentication_repository.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:photo_repository/photo_repository.dart';
import 'package:scbr/blocs/authentication_bloc.dart';
import 'package:scbr/cubits/camera_cubit.dart';
import 'package:scbr/core/theme/app_theme.dart';
import 'package:scbr/screens/main_screen/main_screen.dart';
import 'package:scbr/services/location_service.dart';
import 'package:scbr/screens/login_screen/login_screen.dart';
import 'package:scbr/main.dart';
import 'package:scbr/cubits/pending_items_cubit.dart';
import 'package:scbr/screens/verify_permissions_screen.dart';
import 'package:scbr/services/connectivity_service.dart';
import 'package:scbr/screens/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'package:scbr/cubits/permissions_cubit.dart';
import 'package:scbr/cubits/location_cubit.dart';
import 'package:flutter_background_geolocation/flutter_background_geolocation.dart'
    as bg;
import 'package:scbr/core/constants/constants.dart';

class App extends StatelessWidget {
  App({
    super.key,
    required this.authenticationRepository,
    required this.photoRepository,
    required this.preferences,
  }) {
    _initializeBackgroundLocation();
  }

  final AuthenticationRepository authenticationRepository;
  final SharedPreferences preferences;
  final PhotoRepository photoRepository;

  Future<void> _initializeBackgroundLocation() async {
    final user = await authenticationRepository.getLoggedInUser();

    if (user == null) {
      await authenticationRepository.logOut();
      return;
    }

    final userId = user.userId;

    // Debug log the URL
    debugPrint(
        'Background Location URL: ${Uri.https('speedy.scootercannonball.com', 'user/$userId/locations').toString()}');

    await bg.BackgroundGeolocation.ready(
      bg.Config(
        url:
            Uri.https('speedy.scootercannonball.com', '/user/$userId/locations')
                .toString(),
        method: 'POST',
        httpRootProperty: 'locations',
        locationTemplate:
            '{"is_background_sharing": <%= is_moving %>,"latitude": <%= latitude %>,"longitude": <%= longitude %>,"timestamp_utc": "<%= timestamp %>"}',

        // Location Settings
        desiredAccuracy: bg.Config.DESIRED_ACCURACY_HIGH,
        distanceFilter: AppConstants.defaultDistanceFilter,
        activityType: bg.Config.ACTIVITY_TYPE_AUTOMOTIVE_NAVIGATION,

        // Data Management
        autoSync: true,
        allowIdenticalLocations: false,
        maxBatchSize: 100,
        batchSync: true,
        maxRecordsToPersist: 1500,

        // System Settings
        logLevel: bg.Config.LOG_LEVEL_WARNING,
        locationAuthorizationRequest: 'WhenInUse',
        showsBackgroundLocationIndicator: true,
        foregroundService: true,
        debug: preferences.getBool(AppConstants.bgDebugMode) ?? false,

        notification: bg.Notification(
          title: 'Location Tracking Active',
          text: 'The Cannonball tracks your location for event scoring. '
              'You can manage tracking in Settings.',
          smallIcon: 'drawable/ic_launcher_foreground',
        ),

        backgroundPermissionRationale: bg.PermissionRationale(
          message: 'Your background location is used to track your progress '
              'and validate your scorecard. This can be disabled in Settings.',
          positiveAction: 'Enable Background Location',
          negativeAction: 'Later',
        ),

        locationAuthorizationAlert: {
          'titleWhenNotEnabled': 'Location Services Required',
          'titleWhenOff': 'Location Services Disabled',
          'instructions':
              'Location access is required for event participation and scoring. '
                  'Your location is only shared when you share your location.',
          'cancelButton': 'Cancel',
          'settingsButton': 'Settings'
        },
      ),
    );
  }

  static Future<void> reinitializeBackgroundLocation(
    AuthenticationRepository authRepo,
    SharedPreferences prefs,
  ) async {
    debugPrint('Reinitializing background location service...');

    final user = await authRepo.getLoggedInUser();
    debugPrint(
        'User auth check complete: ${user != null ? 'User found' : 'No user'}');

    if (user == null) {
      debugPrint('No user found, skipping initialization');
      return;
    }

    final userId = user.userId;
    debugPrint('Reconfiguring background location for user: $userId');

    // Stop existing service first
    await bg.BackgroundGeolocation.stop();
    await bg.BackgroundGeolocation.reset();

    // Debug log the URL
    debugPrint(
        'Background Location URL: ${Uri.https('speedy.scootercannonball.com', 'user/$userId/locations').toString()}');

    await bg.BackgroundGeolocation.ready(
      bg.Config(
        url: Uri.https('speedy.scootercannonball.com', 'user/$userId/locations')
            .toString(),
        method: 'POST',
        httpRootProperty: 'locations',
        locationTemplate:
            '{"is_background_sharing": <%= is_moving %>,"latitude": <%= latitude %>,"longitude": <%= longitude %>,"timestamp_utc": "<%= timestamp %>"}',
        desiredAccuracy: bg.Config.DESIRED_ACCURACY_HIGH,
        distanceFilter: AppConstants.defaultDistanceFilter,
        activityType: bg.Config.ACTIVITY_TYPE_AUTOMOTIVE_NAVIGATION,
        autoSync: true,
        allowIdenticalLocations: false,
        maxBatchSize: 100,
        batchSync: true,
        maxRecordsToPersist: 1500,
        logLevel: bg.Config.LOG_LEVEL_WARNING,
        locationAuthorizationRequest: 'WhenInUse',
        showsBackgroundLocationIndicator: true,
        foregroundService: true,
        debug: prefs.getBool(AppConstants.bgDebugMode) ?? false,
        notification: bg.Notification(
          title: 'Location Tracking Active',
          text: 'The Cannonball tracks your location for event scoring. '
              'You can manage tracking in Settings.',
          smallIcon: 'drawable/ic_launcher_foreground',
        ),
      ),
    );

    await bg.BackgroundGeolocation.start();
    debugPrint('Background Location Service Reinitialized & Started');
  }

  @override
  Widget build(BuildContext context) {
    final locationService = LocationService(
      authRepository: authenticationRepository,
    );

    return MultiRepositoryProvider(
      providers: _buildRepositoryProviders(locationService),
      child: MultiBlocProvider(
        providers: _buildBlocProviders(locationService),
        child: const AppView(),
      ),
    );
  }

  List<RepositoryProvider> _buildRepositoryProviders(
    LocationService locationService,
  ) {
    return [
      RepositoryProvider<AuthenticationRepository>(
        create: (context) => authenticationRepository,
      ),
      RepositoryProvider<PhotoRepository>(
        create: (context) => photoRepository,
      ),
      RepositoryProvider<LocationService>(
        create: (context) => locationService,
      ),
    ];
  }

  List<BlocProvider> _buildBlocProviders(
    LocationService locationService,
  ) {
    return [
      BlocProvider<PermissionsCubit>(
        create: (context) => PermissionsCubit(),
      ),
      BlocProvider<ConnectivityCubit>(
        create: (context) => ConnectivityCubit(
          connectivity: Connectivity(),
        ),
      ),
      BlocProvider<AuthenticationBloc>(
        create: (context) => AuthenticationBloc(
          authenticationRepository: authenticationRepository,
        ),
      ),
      BlocProvider<LocationCubit>(
        create: (context) => LocationCubit(
          authenticationRepository: authenticationRepository,
          sharedPreferences: preferences,
          locationService: locationService,
        ),
      ),
      BlocProvider<CameraCubit>(
        create: (context) => CameraCubit(
          permission: Permission.camera,
          cameras: cameras,
          photoRepository: photoRepository,
          userRepo: authenticationRepository,
          locationService: locationService,
        ),
      ),
      BlocProvider<PendingItemsCubit>(
        create: (context) => PendingItemsCubit(photoRepository),
      ),
    ];
  }
}

class AppView extends StatefulWidget {
  const AppView({super.key});

  @override
  AppViewState createState() => AppViewState();
}

class AppViewState extends State<AppView> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  late final AppLifecycleListener _listener;

  NavigatorState get _navigator => _navigatorKey.currentState!;

  @override
  void initState() {
    super.initState();
    _initializeLifecycleListener();
    // Initialize permissions on app startup
    final permissionsCubit = context.read<PermissionsCubit>();
    permissionsCubit.initializePermissions();
  }

  void _initializeLifecycleListener() {
    _listener = AppLifecycleListener(
      onResume: () async {
        final usr =
            await context.read<AuthenticationRepository>().getLoggedInUser();
        if (!mounted) {
          return;
        }
        if (usr == null) {
          context.read<AuthenticationRepository>().logOut();
          return;
        }

        context.read<AuthenticationRepository>().refreshScorecard();

        // Check location permission when app resumes
        final permissionsCubit = context.read<PermissionsCubit>();
        await permissionsCubit.initializePermissions();

        if (!context.mounted) return;

        // If permission is not granted, send to permissions screen
        if (!permissionsCubit.state.locationAllowed) {
          _navigator.pushAndRemoveUntil(
            PermissionsScreen.route(),
            (route) => false,
          );
        }
      },
    );
    WidgetsBinding.instance.addObserver(_listener);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      navigatorObservers: [RouteObserver<ModalRoute<void>>()],
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      builder: (context, child) {
        return Scaffold(
          body: _buildAppWithScaling(context, child),
        );
      },
      onGenerateRoute: (_) => SplashPage.route(),
    );
  }

  Widget _buildAppWithScaling(BuildContext context, Widget? child) {
    final mediaQueryData = MediaQuery.textScalerOf(context);
    final scale = mediaQueryData.scale(1).clamp(0.85, 1.1);

    return MediaQuery(
      data:
          MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
      child: BlocListener<AuthenticationBloc, AuthenticationState>(
        listenWhen: (previous, current) =>
            !current.refreshed && !previous.refreshed,
        listener: _handleAuthenticationStateChange,
        child: child,
      ),
    );
  }

  Future<void> _handleAuthenticationStateChange(
    BuildContext context,
    AuthenticationState state,
  ) async {
    final locationService = context.read<LocationService>();
    final permissionsCubit = context.read<PermissionsCubit>();
    final permissionsState = permissionsCubit.state;

    switch (state.status) {
      case AuthenticationStatus.authenticated:
        if (state.user != null) {
          if (!mounted) return;

          final locationStatus = await Permission.locationWhenInUse.status;

          if (locationStatus.isDenied || locationStatus.isPermanentlyDenied) {
            _navigator.pushAndRemoveUntil<void>(
              PermissionsScreen.route(),
              (route) => false,
            );
            return;
          }

          // Initialize permissions first
          await permissionsCubit.initializePermissions();

          // Only verify if permissions were never granted
          final hasRequiredPermissions = permissionsState.locationAllowed &&
              permissionsState.cameraAllowed &&
              (Platform.isAndroid || permissionsState.photosAllowed);

          if (!hasRequiredPermissions) {
            await permissionsCubit.verifyPermissions();

            // Only show permissions screen if verification failed
            if (!permissionsCubit.state.hasAllRequiredPermissions()) {
              _navigator.pushAndRemoveUntil<void>(
                PermissionsScreen.route(),
                (route) => false,
              );
              return;
            }
          }

          await locationService.handleAuthenticationChanged(
            state.status,
            state.user,
            shouldStartTracking: hasRequiredPermissions,
          );

          if (!mounted) return;

          _navigator.pushAndRemoveUntil<void>(
            MaterialPageRoute(builder: (_) => const MainScreen()),
            (route) => false,
          );
        }
        break;

      case AuthenticationStatus.unauthenticated:
        await locationService.handleAuthenticationChanged(
          state.status,
          null,
          shouldStartTracking: false,
        );

        if (!mounted) return;
        _navigator.pushAndRemoveUntil<void>(
          LoginPage.route(),
          (route) => false,
        );
        break;

      case AuthenticationStatus.refreshed:
        break;

      default:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_listener);
    super.dispose();
  }
}
