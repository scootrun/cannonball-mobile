import 'package:flutter/cupertino.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_background_geolocation/flutter_background_geolocation.dart' as bg;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:scbr/core/constants/constants.dart';
import 'package:scbr/core/theme/app_colors.dart';
import 'package:scbr/core/theme/app_text_styles.dart';
import 'package:scbr/services/snackbar_service.dart';
import 'package:scbr/screens/settings_screen.dart';
import 'package:settings_ui/settings_ui.dart';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';

mixin LocationSettingsMixin on State<SettingsScreen> {
  bool _bgEnabled = false;

  @override
  void initState() {
    super.initState();
    _initializeLocationSettings();

    // Add listener for BG library state changes
    bg.BackgroundGeolocation.onProviderChange((event) {
      if (mounted) {
        setState(() {
          _bgEnabled = event.enabled;
        });
      }
    });
  }

  Future<void> _initializeLocationSettings() async {
    final bgState = await bg.BackgroundGeolocation.state;

    if (mounted) {
      setState(() {
        _bgEnabled = bgState.enabled;
      });
    }
  }

  Future<bool> _handleBackgroundLocationToggle(bool value) async {
    try {
      if (value) {
        await bg.BackgroundGeolocation.start();
      } else {
        await bg.BackgroundGeolocation.stop();
        // Reset frequency settings when disabling
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(AppConstants.bgPedestrianMode, false);
      }

      setState(() {
        _bgEnabled = value;
      });

      return true;
    } catch (e) {
      if (!mounted) return false;
      SnackBarService.showError(
        context,
        'Failed to ${value ? 'enable' : 'disable'} background tracking',
      );
      return false;
    }
  }

  String _getPermissionStatusText(PermissionStatus status) {
    switch (status) {
      case PermissionStatus.denied:
        return 'Denied';
      case PermissionStatus.granted:
        return 'Granted';
      case PermissionStatus.restricted:
        return 'Restricted';
      case PermissionStatus.limited:
        return 'Limited';
      case PermissionStatus.permanentlyDenied:
        return 'Disabled';
      case PermissionStatus.provisional:
        return 'Provisional';
    }
  }

  AbstractSettingsTile _buildPermissionTile({
    required Permission permission,
    required String title,
    bool isPreciseLocation = false,
  }) {
    if (isPreciseLocation) {
      return CustomSettingsTile(
        child: FutureBuilder<bg.Location>(
          future: bg.BackgroundGeolocation.getCurrentPosition(),
          builder: (context, snapshot) {
            String status = 'Denied';
            if (snapshot.hasData) {
              status = snapshot.data != null ? 'Enabled' : 'Disabled';
            }

            return SettingsTile(
              title: Text(title, style: AppTextStyles.settingsTileTitle),
              value: Text(status,
                  style: AppTextStyles.settingsTileTitle.copyWith(
                    color: status == 'Disabled' || status == 'Denied' ? AppColors.red : AppColors.green,
                  )),
              onPressed: (context) async => await openAppSettings(),
            );
          },
        ),
      );
    }

    return CustomSettingsTile(
      child: FutureBuilder<PermissionStatus>(
        future: permission.status,
        builder: (context, snapshot) {
          String status = snapshot.hasData ? _getPermissionStatusText(snapshot.data!) : 'Checking...';
          return SettingsTile(
            title: Text(title, style: AppTextStyles.settingsTileTitle),
            value: Text(status,
                style: AppTextStyles.settingsTileTitle.copyWith(
                  color: status == 'Granted' ? AppColors.black : AppColors.black,
                )),
            onPressed: (context) async => await openAppSettings(),
          );
        },
      ),
    );
  }

  AbstractSettingsSection buildLocationSettingsSection() {
    return SettingsSection(
      title: const Text('Permissions & Sharing', style: AppTextStyles.settingsTitle),
      margin: const EdgeInsetsDirectional.only(bottom: 48),
      tiles: [
        _buildPermissionTile(
          permission: Permission.camera,
          title: 'Camera Access',
        ),
        if (Platform.isAndroid)
          CustomSettingsTile(
            child: FutureBuilder<AndroidDeviceInfo>(
              future: DeviceInfoPlugin().androidInfo,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();
                final permission = snapshot.data!.version.sdkInt <= 32 ? Permission.storage : Permission.photos;
                return _buildPermissionTile(
                  permission: permission,
                  title: 'Save Photos to Gallery',
                );
              },
            ),
          ),
        if (Platform.isIOS)
          _buildPermissionTile(
            permission: Permission.photosAddOnly,
            title: 'Save Photos to Gallery',
          ),
        _buildPermissionTile(
          permission: Permission.locationWhenInUse,
          title: 'Location While Using App',
        ),
        _buildPermissionTile(
          permission: Permission.locationAlways,
          title: 'Location Always',
        ),
        if (!Platform.isIOS)
          _buildPermissionTile(
            permission: Permission.activityRecognition,
            title: 'Motion Status',
          ),

        // Background location toggle remains unchanged
        CustomSettingsTile(
          child: FutureBuilder<PermissionStatus>(
            future: Permission.locationAlways.status,
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data!.isGranted) {
                return SettingsTile.switchTile(
                  title: const Text(
                    'Enable Background Location',
                    style: AppTextStyles.settingsTileTitle,
                  ),
                  initialValue: _bgEnabled,
                  enabled: true,
                  activeSwitchColor: AppColors.success,
                  onToggle: _handleBackgroundLocationToggle,
                );
              }
              return SettingsTile(
                title: const Text(
                  'Background Location Sharing',
                  style: AppTextStyles.settingsTileTitle,
                ),
                value: Text('Unavailable',
                    style: AppTextStyles.settingsTileTitle.copyWith(
                      color: AppColors.black,
                    )),
                onPressed: (context) async {
                  await openAppSettings();
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<bool> checkMotionActivityCapability() async {
    try {
      final state = await bg.BackgroundGeolocation.state;
      return state.isMoving ?? false;
    } catch (e) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingsList(
      sections: <AbstractSettingsSection>[
        buildLocationSettingsSection(),
      ],
    );
  }
}
