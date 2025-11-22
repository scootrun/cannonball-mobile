import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import 'package:scbr/cubits/permissions_cubit.dart';
import 'package:scbr/cubits/permissions_state.dart';
import 'package:scbr/core/theme/app_colors.dart';
import 'package:device_info_plus/device_info_plus.dart';

class PermissionStatusIcons extends StatelessWidget {
  const PermissionStatusIcons({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PermissionsCubit, PermissionsState>(
      builder: (context, permissions) {
        // Get screen height and determine sizes
        final screenHeight = MediaQuery.of(context).size.height;
        final double size = screenHeight < 700 ? 28 : 36;
        final double padding = screenHeight < 700 ? 8 : 16;

        const allowedColor = AppColors.green;
        const notAllowedColor = AppColors.red;
        const disabledColor = AppColors.grey;

        return Column(
          children: [
            FutureBuilder<bool>(
              future: _checkLocationPermission(),
              builder: (context, snapshot) {
                final isAllowed = snapshot.data ?? false;
                return _buildIcon(
                  CupertinoIcons.flag_circle_fill,
                  CupertinoIcons.flag_circle,
                  isAllowed,
                  size,
                  allowedColor,
                  notAllowedColor,
                );
              },
            ),
            SizedBox(height: padding),
            FutureBuilder<bool>(
              future: _checkCameraPermission(),
              builder: (context, snapshot) {
                final isAllowed = snapshot.data ?? false;
                return _buildIcon(
                  CupertinoIcons.camera_circle_fill,
                  CupertinoIcons.camera_circle,
                  isAllowed,
                  size,
                  allowedColor,
                  notAllowedColor,
                );
              },
            ),
            SizedBox(height: padding),
            _buildBackgroundLocationIcon(
              permissions.backgroundLocationAllowed,
              permissions.backgroundLocationEnabled,
              size,
              allowedColor,
              notAllowedColor,
              disabledColor,
            ),
          ],
        );
      },
    );
  }

  Future<bool> _checkLocationPermission() async {
    final status = await Permission.locationWhenInUse.status;
    return status.isGranted;
  }

  Future<bool> _checkCameraPermission() async {
    final status = await Permission.camera.status;
    return status.isGranted;
  }

  Future<bool> _checkPhotosPermission() async {
    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      if (androidInfo.version.sdkInt <= 32) {
        final status = await Permission.storage.status;
        return status.isGranted;
      } else {
        final status = await Permission.photos.status;
        return status.isGranted;
      }
    }
    final status = await Permission.photosAddOnly.status;
    return status.isGranted;
  }

  Widget _buildIcon(
    IconData allowedIcon,
    IconData notAllowedIcon,
    bool isAllowed,
    double size,
    Color allowedColor,
    Color notAllowedColor,
  ) {
    return Icon(
      isAllowed ? allowedIcon : notAllowedIcon,
      size: size,
      color: isAllowed ? allowedColor : notAllowedColor,
    );
  }

  Widget _buildBackgroundLocationIcon(
    bool isAllowed,
    bool isEnabled,
    double size,
    Color allowedColor,
    Color notAllowedColor,
    Color disabledColor,
  ) {
    // Not granted = red outline icon
    if (!isAllowed) {
      return Icon(
        CupertinoIcons.location_circle, // outline version
        size: size,
        color: notAllowedColor, // red
      );
    }

    // Permission granted but BG library not enabled = gray filled icon
    if (!isEnabled) {
      return Icon(
        CupertinoIcons.location_circle_fill, // filled version
        size: size,
        color: disabledColor, // gray
      );
    }

    // Permission granted and BG library enabled = green filled icon
    return Icon(
      CupertinoIcons.location_circle_fill, // filled version
      size: size,
      color: allowedColor, // green
    );
  }
}
