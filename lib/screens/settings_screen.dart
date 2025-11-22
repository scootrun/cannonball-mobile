import 'dart:io';
import 'package:authentication_repository/authentication_repository.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_background_geolocation/flutter_background_geolocation.dart' as bg;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:scbr/blocs/authentication_bloc.dart';
import 'package:scbr/cubits/location_cubit.dart';
import 'package:settings_ui/settings_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:scbr/core/constants/constants.dart';
import 'package:scbr/services/snackbar_service.dart';
import 'package:scbr/core/theme/app_colors.dart';
import 'package:scbr/core/theme/app_text_styles.dart';
import 'package:scbr/screens/login_screen/login_screen.dart' show LoginPage;
import 'package:scbr/mixins/location_settings_mixin.dart';
import 'package:scbr/app.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  static Route route() {
    return MaterialPageRoute<void>(builder: (_) => const SettingsScreen());
  }

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with LocationSettingsMixin {
  bool debug = false;
  bool walker = false;

  @override
  void initState() {
    bg.BackgroundGeolocation.state.then((value) => setState(() {
          debug = value.debug ?? false;
        }));
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    var scaffold = Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.red,
        title: const Text(
          "App Settings & Preferences",
          style: AppTextStyles.appBar,
        ),
        centerTitle: true,
      ),
      body: BlocBuilder<AuthenticationBloc, AuthenticationState>(
        builder: (context, state) {
          if (state.user == null) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }
          final user = state.user!;

          return BlocConsumer<LocationCubit, LocationState>(
            listener: (context, state) {
              if (state is BackgroundRefreshNotAllowed) {
                SnackBarService.showWarning(
                  context,
                  'To enable background location sharing, please grant the app permission to always access your location in device settings. This is required for rider tracking and scoring during the event.',
                );
              }
            },
            builder: (context, state) {
              return FutureBuilder(
                future: _getLocationPermissionDescription(),
                key: UniqueKey(),
                builder: (context, state) {
                  return SettingsList(
                    sections: [
                      SettingsSection(
                        title: const Text('Rider Information', style: AppTextStyles.settingsTitle),
                        margin: const EdgeInsetsDirectional.only(bottom: 48),
                        tiles: [
                          SettingsTile(
                            title: Text(user.name, style: AppTextStyles.settingsTileTitle),
                            value: Text('#${user.riderNumber}', style: AppTextStyles.settingsTileValue),
                          ),
                          SettingsTile(
                            title: Text(user.scooterMakeModel, style: AppTextStyles.settingsTileTitle),
                            value: Text(
                              user.scooterDisplacement,
                              style: AppTextStyles.settingsTileValue,
                            ),
                          ),
                          SettingsTile(
                            title: const Text('Handicap & Class', style: AppTextStyles.settingsTileTitle),
                            value: Text(user.scooterHandicapClass, style: AppTextStyles.settingsTileValue),
                          ),
                          SettingsTile(
                            title: const Text('Registration', style: AppTextStyles.settingsTileTitle),
                            value: Text(user.registration, style: AppTextStyles.settingsTileValue),
                          ),
                          SettingsTile(
                            title: const Text('Refresh Rider Data', style: AppTextStyles.settingsTileTitle),
                            trailing: const Icon(CupertinoIcons.arrow_clockwise, color: AppColors.black),
                            onPressed: (context) async {
                              final rep = context.read<AuthenticationRepository>();
                              await HapticFeedback.heavyImpact();
                              final value = await rep.refresh();
                              await HapticFeedback.lightImpact();
                              rep.add(AuthenticationStatus.refreshed);

                              if (!context.mounted) return;

                              if (value?.isNotEmpty == true) {
                                await HapticFeedback.mediumImpact();
                                await HapticFeedback.lightImpact();
                                await HapticFeedback.heavyImpact();
                              } else {
                                SnackBarService.showError(
                                  context,
                                  'Something went wrong while refreshing your data, please try again later.',
                                );
                              }
                            },
                          ),
                        ],
                      ),
                      buildLocationSettingsSection(),
                      SettingsSection(
                        title: const Text('Application Settings', style: AppTextStyles.settingsTitle),
                        margin: const EdgeInsetsDirectional.only(bottom: 64),
                        tiles: [
                          // Only show Reset Location Cache tile in production

                          SettingsTile(
                            title: const Text('Reset Location Cache', style: AppTextStyles.settingsTileTitle),
                            trailing: const Icon(CupertinoIcons.waveform_path_badge_minus, color: AppColors.black),
                            onPressed: (context) async {
                              // Show confirmation dialog
                              final shouldReset = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  backgroundColor: Theme.of(context).colorScheme.surface,
                                  title: const Text(
                                    'Reset Location Cache',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Effra',
                                    ),
                                  ),
                                  content: const Text(
                                    'Are you sure you want to reset the location cache?',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                  actionsAlignment: MainAxisAlignment.spaceEvenly,
                                  actions: [
                                    SizedBox(
                                      width: 120,
                                      child: TextButton(
                                        onPressed: () => Navigator.of(context).pop(false),
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.white,
                                          alignment: Alignment.center,
                                        ),
                                        child: const Text('Cancel', textAlign: TextAlign.center),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 120,
                                      child: TextButton(
                                        onPressed: () => Navigator.of(context).pop(true),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.red,
                                          alignment: Alignment.center,
                                        ),
                                        child: const Text('Reset', textAlign: TextAlign.center),
                                      ),
                                    ),
                                  ],
                                ),
                              );

                              if (shouldReset == true && context.mounted) {
                                await bg.BackgroundGeolocation.destroyLocations();
                                if (!context.mounted) return;
                                SnackBarService.showSuccess(
                                  context,
                                  'Location Cache Reset',
                                );
                              }
                            },
                          ),
                          SettingsTile(
                            title: const Text('Restart Location Service', style: AppTextStyles.settingsTileTitle),
                            trailing: const Icon(CupertinoIcons.arrow_2_circlepath, color: AppColors.black),
                            onPressed: (context) async {
                              try {
                                final authRepo = context.read<AuthenticationRepository>();
                                await App.reinitializeBackgroundLocation(
                                  authRepo,
                                  await SharedPreferences.getInstance(),
                                );
                                if (!context.mounted) return;
                                SnackBarService.showSuccess(
                                  context,
                                  'Location service reinitialized successfully',
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                SnackBarService.showError(
                                  context,
                                  'Failed to reinitialize: ${e.toString()}',
                                );
                              }
                            },
                          ),
                          SettingsTile(
                            title: const Text("Version", style: AppTextStyles.settingsTileTitle),
                            value: FutureBuilder(
                              builder: (a, b) {
                                if (b.hasData) {
                                  return Text(
                                    (b.data as PackageInfo).version,
                                    style: AppTextStyles.settingsTileValue,
                                  );
                                }
                                return const Text('');
                              },
                              future: PackageInfo.fromPlatform(),
                            ),
                          ),
                          // In settings_screen.dart, find the logout SettingsTile and replace just that part:
                          SettingsTile(
                            title: const Text('Logout', style: AppTextStyles.settingsTileTitle),
                            trailing: const Icon(CupertinoIcons.exclamationmark_octagon_fill, color: AppColors.black),
                            onPressed: (context) async {
                              // Show confirmation dialog
                              final shouldLogout = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  backgroundColor: Theme.of(context).colorScheme.surface,
                                  title: const Text(
                                    'Logout',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Effra',
                                    ),
                                  ),
                                  content: const Text(
                                    'Are you sure you want to log out?',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                  actionsAlignment: MainAxisAlignment.spaceEvenly,
                                  actions: [
                                    SizedBox(
                                      width: 120,
                                      child: TextButton(
                                        onPressed: () => Navigator.of(context).pop(false),
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.white,
                                          alignment: Alignment.center,
                                        ),
                                        child: const Text('Cancel', textAlign: TextAlign.center),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 120,
                                      child: TextButton(
                                        onPressed: () => Navigator.of(context).pop(true),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.red,
                                          alignment: Alignment.center,
                                        ),
                                        child: const Text('Logout', textAlign: TextAlign.center),
                                      ),
                                    ),
                                  ],
                                ),
                              );

                              if (shouldLogout == true && context.mounted) {
                                try {
                                  // 1. First disable background location
                                  await context.read<LocationCubit>().updateBackgroundLocation(false);

                                  if (!context.mounted) return;

                                  // 2. Trigger logout first
                                  context.read<AuthenticationBloc>().add(const AuthenticationLogoutRequested());

                                  if (!context.mounted) return;

                                  // 3. Then navigate to login screen after logout is triggered
                                  Navigator.of(context).pushAndRemoveUntil(
                                    LoginPage.route(),
                                    (route) => false,
                                  );
                                } catch (e) {
                                  if (!context.mounted) return;
                                  SnackBarService.showError(
                                    context,
                                    'An error occurred during logout. Please try again.',
                                  );
                                }
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                    platform: DevicePlatform.iOS,
                    lightTheme: const SettingsThemeData(
                      settingsListBackground: Colors.white,
                      settingsSectionBackground: Colors.white,
                      dividerColor: Colors.black,
                    ),
                    darkTheme: const SettingsThemeData(
                        settingsListBackground: Colors.white,
                        settingsSectionBackground: Colors.white,
                        dividerColor: Colors.black,
                        trailingTextColor: Colors.black,
                        titleTextColor: Colors.black,
                        leadingIconsColor: Colors.black,
                        tileHighlightColor: Colors.transparent),
                  );
                },
              );
            },
          );
        },
      ),
    );
    return scaffold;
  }

  Future<void> prominentDisclose(BuildContext parent, bool value) async {
    if (!parent.mounted) return;
    showDialog(
      context: parent,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          actions: [
            TextButton(
              child: const Text('Not Now'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Agree'),
              onPressed: () async {
                Navigator.of(context).pop();
                await promoteToAlways(parent, value);
              },
            ),
          ],
          title: const Text('Location Sharing'),
          content: const Text(
              "The Cannonball app collects location data for continuous rider tracking, even when not in active use, ensuring accurate scoring and an enhanced event experience. Location tracking will automatically stop once the Cannonball ends."),
        );
      },
    );
  }

  Future<void> promoteToAlways(BuildContext context, bool value) async {
    await bg.BackgroundGeolocation.setConfig(
      bg.Config(
        locationAuthorizationRequest: 'Always',
      ),
    );

    final perm = await bg.BackgroundGeolocation.requestPermission();
    if (!context.mounted) return;

    if (perm != bg.ProviderChangeEvent.AUTHORIZATION_STATUS_ALWAYS) {
      await bg.BackgroundGeolocation.setConfig(
        bg.Config(
          locationAuthorizationRequest: 'WhileInUse',
        ),
      );
      if (!context.mounted) return;
      SnackBarService.showWarning(
        context,
        "To share your location in the background during the Scooter Cannonball, please enable always-on location access. This ensures continuous tracking and scoring throughout the event.",
      );
    } else {
      if (!value) {
        final pref = await SharedPreferences.getInstance();
        await pref.setBool(
          AppConstants.bgDebugMode,
          false,
        );
        await pref.setBool(
          AppConstants.bgPedestrianMode,
          false,
        );
        setState(() {
          debug = false;
          walker = false;
        });
      }
      if (!context.mounted) return;
      SnackBarService.showSuccess(
        context,
        "Background location sharing has been disabled",
      );
    }
  }

  Future<Widget?> _getLocationPermissionDescription() async {
    final x = await Permission.locationAlways.status;

    if (x.isPermanentlyDenied && Platform.isAndroid) {
      return const Text(
        "For accurate tracking and scoring during the Scooter Cannonball, please enable always-on location access. If previously denied, update your device settings to allow location access for the Cannonball app.",
        style: TextStyle(
          fontSize: 12,
          fontFamily: 'Effra',
          fontWeight: FontWeight.normal,
        ),
      );
    }
    return null;
  }
}
