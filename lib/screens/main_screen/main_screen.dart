import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dialogs/flutter_dialogs.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:scbr/blocs/authentication_bloc.dart';
import 'package:scbr/screens/camera_screen.dart';
import 'package:scbr/core/theme/app_colors.dart';
import 'package:scbr/cubits/location_cubit.dart';
import 'package:scbr/cubits/pending_items_cubit.dart';
import 'package:scbr/cubits/permissions_cubit.dart';
import 'package:scbr/screens/main_screen/permission_status_icons.dart';
import 'package:scbr/screens/main_screen/pending_photos.dart';
import 'package:scbr/screens/main_screen/share_location_button.dart';
import 'package:scbr/screens/scorecards_screen.dart';
import 'package:scbr/screens/settings_screen.dart';
import 'package:scbr/screens/webview_screen.dart';
import 'package:scbr/services/snackbar_service.dart';
import 'package:scbr/core/theme/app_text_styles.dart';
import 'package:flutter_background_geolocation/flutter_background_geolocation.dart' as bg;

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  Timer? _permissionCheckTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeScreen();
  }

  Future<void> _initializeScreen() async {
    // Initial permission check
    await _verifyAllPermissions();
    if (!mounted) return;
    await context.read<PendingItemsCubit>().loadPending();

    // Set up periodic permission check
    _permissionCheckTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (mounted) {
        _verifyAllPermissions();
      }
    });
  }

  Future<void> _verifyAllPermissions() async {
    if (!mounted) return;

    final permissionsCubit = context.read<PermissionsCubit>();
    final currentState = permissionsCubit.state;

    // Get current permission states
    final cameraStatus = await Permission.camera.status;
    final locationStatus = await Permission.locationWhenInUse.status;
    final photosStatus = await Permission.photos.status;
    final locationAlwaysStatus = await Permission.locationAlways.status;
    final bgState = await bg.BackgroundGeolocation.state;

    // Update cubit with verified states
    permissionsCubit.updatePermissions(
      cameraAllowed: cameraStatus.isGranted,
      locationAllowed: locationStatus.isGranted,
      photosAllowed: photosStatus.isGranted || Platform.isAndroid,
      backgroundLocationAllowed: locationAlwaysStatus.isGranted,
      backgroundLocationEnabled: bgState.enabled && locationAlwaysStatus.isGranted,
      permanentlyDenied: currentState.permanentlyDenied,
    );
  }

  @override
  void dispose() {
    _permissionCheckTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _verifyAllPermissions();
    }
  }

  void _handleLocationState(BuildContext context, LocationState state) {
    if (state is LocationStateUploadedBackground && mounted) {
      SnackBarService.showSuccess(
        context,
        'Pending Photos Successfully Uploaded',
      );
    }
    if (state is LocationStateRecordedBackground && mounted) {
      context.read<PendingItemsCubit>().loadPending();
      SnackBarService.showSuccess(
        context,
        'Background Location Successfully Recorded',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LocationCubit, LocationState>(
      listener: _handleLocationState,
      builder: (context, state) {
        return SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isSmallDevice = constraints.maxHeight < 700;

              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: isSmallDevice ? 6 : 8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildHeader(isSmallDevice),
                    SizedBox(height: isSmallDevice ? 8 : 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: _buildMainButtons(isSmallDevice),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildHeader(bool isSmallDevice) {
    return BlocBuilder<PendingItemsCubit, PendingItems>(
      builder: (context, state) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final containerWidth = constraints.maxWidth;
            // Adjust logo size and image based on device size
            final logoSize = isSmallDevice
                ? min(containerWidth * 0.5, 200.0) // Smaller size for small devices
                : min(containerWidth * 0.7, 450.0);

            return SizedBox(
              width: min(containerWidth, 600.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(
                    width: 40,
                    child: PendingPhotos(),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: isSmallDevice ? 8 : 16, bottom: isSmallDevice ? 8 : 16),
                      child: Center(
                        child: Image.asset(
                          isSmallDevice ? 'assets/images/alien_rider.png' : 'assets/images/logo_new.png',
                          height: logoSize,
                          width: logoSize,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 40,
                    child: PermissionStatusIcons(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMainButtons(bool isSmallDevice) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final buttonWidth = min(constraints.maxWidth, 600.0);

        return SizedBox(
          width: buttonWidth,
          child: Column(
            children: [
              _buildCheckpointPhotoButton(),
              SizedBox(height: isSmallDevice ? 16 : 12),
              const ShareLocationButton(),
              SizedBox(height: isSmallDevice ? 16 : 12),
              _buildTouristPhotoButton(),
              SizedBox(height: isSmallDevice ? 16 : 12),
              _buildScorecardButton(),
              SizedBox(height: isSmallDevice ? 16 : 12),
              _buildRegistrationButton(),
              SizedBox(height: isSmallDevice ? 16 : 12),
              _buildSettingsButton(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCheckpointPhotoButton() {
    return ElevatedButton(
      onPressed: () => _handleCheckpointPhoto(),
      style: _getPrimaryButtonStyle(),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.grid_circle,
            color: Theme.of(context).colorScheme.primary,
            size: MediaQuery.of(context).size.height < 700 ? 30 : 40,
          ),
          const Spacer(),
          const Text(
            'Take Scoring Photo',
            style: AppTextStyles.buttonPrimary,
          ),
          const Spacer(),
          Icon(
            CupertinoIcons.grid_circle,
            color: AppColors.white,
            size: MediaQuery.of(context).size.height < 700 ? 30 : 40,
          ),
        ],
      ),
    );
  }

  Future<void> _handleCheckpointPhoto() async {
    await Permission.camera.request().then(
      (value) {
        if (value != PermissionStatus.granted && mounted) {
          SnackBarService.showWarning(
            context,
            'Camera access needed for checkin photos. Please enable in settings.',
          );
          openAppSettings();
        } else {
          if (mounted) {
            Navigator.of(context).push(CameraScreen.route('checkin'));
          }
        }
      },
    );
  }

  Widget _buildScorecardButton() {
    return ElevatedButton(
      onPressed: () {
        Navigator.push(context, ScorecardsScreen.route());
      },
      style: _getSecondaryButtonStyle(),
      child: const Text(
        'Scorecard & Results',
        style: AppTextStyles.buttonSecondary,
      ),
    );
  }

  Widget _buildTouristPhotoButton() {
    return ElevatedButton(
      onPressed: () => _handleTouristPhotoPress(),
      style: _getPrimaryButtonStyle(),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.square_favorites_alt,
            color: Theme.of(context).colorScheme.primary,
            size: MediaQuery.of(context).size.height < 700 ? 30 : 40,
          ),
          const Spacer(),
          const Text(
            'Take Tourist Photo',
            style: AppTextStyles.buttonPrimary,
          ),
          const Spacer(),
          Icon(
            CupertinoIcons.grid_circle,
            color: AppColors.white,
            size: MediaQuery.of(context).size.height < 700 ? 30 : 40,
          ),
        ],
      ),
    );
  }

  Widget _buildRegistrationButton() {
    return ElevatedButton(
      onPressed: () => _navigateToWebView('Rider Registration', 'registration'),
      style: _getSecondaryButtonStyle(),
      child: const Text(
        'Rider Registration',
        style: AppTextStyles.buttonSecondary,
      ),
    );
  }

  Widget _buildSettingsButton() {
    return ElevatedButton(
      onPressed: () {
        Navigator.of(context).push(SettingsScreen.route());
      },
      style: _getSecondaryButtonStyle(),
      child: const Text(
        'App Settings & Preferences',
        style: AppTextStyles.buttonSecondary,
      ),
    );
  }

  ButtonStyle _getPrimaryButtonStyle() {
    return FilledButton.styleFrom(
      backgroundColor: AppColors.primaryButton,
      minimumSize: MediaQuery.of(context).size.height < 700 ? const Size.fromHeight(40) : const Size.fromHeight(55),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.primaryButtonText, width: 2),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  ButtonStyle _getSecondaryButtonStyle() {
    return FilledButton.styleFrom(
      backgroundColor: Colors.white,
      minimumSize: MediaQuery.of(context).size.height < 700 ? const Size.fromHeight(40) : const Size.fromHeight(55),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.primaryButtonText, width: 2),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  Future<void> _handleTouristPhotoPress() async {
    await Permission.camera.request().then((value) {
      if (value != PermissionStatus.granted && mounted) {
        showPlatformDialog(
          context: context,
          builder: (context) {
            return Scaffold(
              body: Center(
                child: ElevatedButton(
                  child: const Text(
                    'The app needs access to your camera and location services in order to take a tourist photo.',
                  ),
                  onPressed: () => openAppSettings(),
                ),
              ),
            );
          },
        );
      } else {
        if (mounted) {
          Navigator.of(context).push(CameraScreen.route('tourist'));
        }
      }
    });
  }

  void _navigateToWebView(String title, String route) {
    final user = context.read<AuthenticationBloc>().state.user!;
    Navigator.push(
      context,
      WebviewScreen.route(
        user.accessToken,
        title,
        route,
      ),
    );
  }
}
