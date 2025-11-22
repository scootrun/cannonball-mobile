import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dialogs/flutter_dialogs.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:scbr/core/theme/app_text_styles.dart';
import 'package:scbr/cubits/location_cubit.dart';
import 'package:scbr/cubits/pending_items_cubit.dart';
import 'package:scbr/services/snackbar_service.dart';

class ShareLocationButton extends StatefulWidget {
  const ShareLocationButton({super.key});

  @override
  State<ShareLocationButton> createState() => _ShareLocationButtonState();
}

class _ShareLocationButtonState extends State<ShareLocationButton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<bool> _checkLocationPermission() async {
    final status = await Permission.locationWhenInUse.status;
    // Add precisionPermission check for iOS 14+
    if (Platform.isIOS) {
      final precisionPermission = await Permission.locationWhenInUse.serviceStatus;
      return (status == PermissionStatus.granted || status == PermissionStatus.limited) &&
          precisionPermission == ServiceStatus.enabled;
    }
    return status == PermissionStatus.granted || status == PermissionStatus.limited;
  }

  Future<void> _openSettings() async {
    if (await openAppSettings()) {
      debugPrint('App settings opened successfully');
    } else {
      debugPrint('Failed to open app settings');
    }
  }

  void _handleLocationStateListener(BuildContext context, LocationState state) {
    if (state is LocationStateRequested) {
      _controller.repeat();
    } else {
      _controller.stop();
      _controller.reset();
    }

    if (state is LocationStateError) {
      _showErrorDialog(context, state.message); // Changed from state.ex to state.message
    }

    if (state is LocationStateSaved) {
      SnackBarService.showSuccess(
        context,
        'Location saved. Upload will resume when connectivity is available.',
      );
    }

    if (state is LocationStateErrorNoInternet) {
      SnackBarService.showWarning(
        context,
        'No cellular service. Location saved to upload later.',
      );
    }

    if (state is LocationStateUploaded) {
      SnackBarService.showSuccess(
        context,
        state.response,
      );
    }
  }

  void _showErrorDialog(BuildContext context, String message) {
    final buttonColor = Theme.of(context).colorScheme.onPrimary;
    showPlatformDialog(
      context: context,
      builder: (context) {
        return BasicDialogAlert(
          title: const Text('Whoops!'),
          content: Text(message),
          actions: [
            BasicDialogAction(
              title: Text(
                'Ok',
                style: TextStyle(
                  color: buttonColor,
                ),
              ),
              onPressed: () {
                Navigator.pop(context);
              },
            )
          ],
        );
      },
    );
  }

  void _showPermissionDialog(BuildContext context) {
    final buttonColor = Theme.of(context).colorScheme.onPrimary;
    showPlatformDialog(
      context: context,
      builder: (dialogContext) => BasicDialogAlert(
        title: const Text('Location Permission Required'),
        content: const Text(
          'This app needs location access to share your location. Please enable it in Settings.',
        ),
        actions: [
          BasicDialogAction(
            title: Text(
              'Cancel',
              style: TextStyle(
                color: buttonColor,
              ),
            ),
            onPressed: () => Navigator.pop(dialogContext),
          ),
          BasicDialogAction(
            title: Text(
              'Settings',
              style: TextStyle(
                color: buttonColor,
              ),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _openSettings();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<LocationCubit, LocationState>(
      listener: _handleLocationStateListener,
      child: BlocBuilder<LocationCubit, LocationState>(
        builder: (context, state) {
          return ElevatedButton(
            onPressed: () => _handleButtonPress(context, state),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              minimumSize:
                  MediaQuery.of(context).size.height < 700 ? const Size.fromHeight(40) : const Size.fromHeight(55),
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: Colors.black, width: 2),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Row(
              children: [
                RotationTransition(
                  turns: _controller,
                  child: Icon(
                    CupertinoIcons.flag,
                    color: Colors.black,
                    size: MediaQuery.of(context).size.height < 700 ? 30 : 40,
                  ),
                ),
                const Spacer(),
                const Text(
                  'Share Your Location',
                  style: AppTextStyles.buttonPrimary,
                ),
                const Spacer(),
                Icon(
                  CupertinoIcons.grid_circle,
                  color: Colors.white,
                  size: MediaQuery.of(context).size.height < 700 ? 30 : 40,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleButtonPress(BuildContext context, LocationState state) async {
    if (state is LocationStateRequested) {
      return;
    }

    try {
      final hasLocationPermission = await _checkLocationPermission();
      if (!hasLocationPermission && context.mounted) {
        final permissionResult = await Permission.locationWhenInUse.request();
        if (permissionResult != PermissionStatus.granted && context.mounted) {
          _showPermissionDialog(context);
          return;
        }
      }

      if (!context.mounted) return;

      HapticFeedback.heavyImpact();
      HapticFeedback.heavyImpact();
      HapticFeedback.heavyImpact();

      await context.read<LocationCubit>().requestForegroundLocation();
      if (!context.mounted) return;

      context.read<PendingItemsCubit>().loadPending();
    } catch (e) {
      if (context.mounted) {
        _showErrorDialog(context, 'Failed to access location services: ${e.toString()}');
      }
    }
  }
}
