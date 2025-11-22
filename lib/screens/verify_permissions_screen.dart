import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:scbr/screens/home_screen.dart';
import 'package:scbr/core/theme/app_colors.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  static Route route() {
    return MaterialPageRoute<void>(builder: (_) => const PermissionsScreen());
  }

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> with WidgetsBindingObserver {
  bool cameraAllowed = false;
  bool locationAllowed = false;
  bool photosAllowed = false;
  bool permanentlyDenied = false;
  bool requesting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions().then((_) {
      if (!mounted) return;
      if (!locationAllowed || !cameraAllowed || !photosAllowed) {
        requestPermission(context);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // App has returned to the foreground; refresh permissions state
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    final cameraStatus = await Permission.camera.status;
    final locationStatus = await Permission.locationWhenInUse.status;
    final photosStatus = Platform.isIOS ? await Permission.photosAddOnly.status : await Permission.photos.status;

    if (mounted) {
      setState(() {
        cameraAllowed = cameraStatus.isGranted;
        locationAllowed = locationStatus.isGranted || locationStatus.isLimited;
        photosAllowed = Platform.isAndroid || photosStatus.isGranted;
        permanentlyDenied =
            cameraStatus.isPermanentlyDenied || locationStatus.isPermanentlyDenied || photosStatus.isPermanentlyDenied;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Column(
              children: [
                const SizedBox(height: 8),
                _buildSafetySection(),
                const SizedBox(height: 24),
                _buildPermissionsSection(),
                const SizedBox(height: 24),
                _buildPermissionStatus(),
                const SizedBox(height: 24),
                _buildActionButton(),
                const SizedBox(height: 8),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSafetySection() {
    // Get screen height
    final screenHeight = MediaQuery.of(context).size.height;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.red,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Column(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Colors.white,
                size: 32,
              ),
              SizedBox(height: 5),
              Text(
                'Safety First',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Effra',
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Do not interact with the app or your phone while operating any vehicle. Always pull over to a safe location before using any features in the app.',
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'Effra',
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPermissionsSection() {
    return Column(
      children: [
        const Text(
          'Required Permissions',
          style: TextStyle(
            color: Colors.black,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            fontFamily: 'Effra',
          ),
        ),
        const SizedBox(height: 24),
        _buildPermissionItem(
          icon: Icons.location_on_outlined,
          title: 'Location',
          isGranted: locationAllowed,
          description: 'Required for tracking and scoring',
        ),
        const SizedBox(height: 8),
        _buildPermissionItem(
          icon: Icons.camera_alt_outlined,
          title: 'Camera',
          isGranted: cameraAllowed,
          description: 'Required for scorecard photos',
        ),
        const SizedBox(height: 8),
        _buildPermissionItem(
          icon: Icons.photo_library_outlined,
          title: 'Photos',
          isGranted: photosAllowed,
          description: 'Required for uploading photos',
        ),
      ],
    );
  }

  Widget _buildPermissionItem({
    required IconData icon,
    required String title,
    required bool isGranted,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.black,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: Colors.black,
            size: 24,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Effra',
                  ),
                ),
                Text(
                  description,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 15,
                    fontFamily: 'Effra',
                  ),
                ),
              ],
            ),
          ),
          Icon(
            isGranted ? Icons.check_circle : Icons.stop_circle,
            color: isGranted ? AppColors.success : AppColors.error,
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionStatus() {
    if (locationAllowed && cameraAllowed && photosAllowed) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.success,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text(
              'All permissions granted',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildActionButton() {
    final allPermissionsGranted = locationAllowed && cameraAllowed && photosAllowed;

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.primaryButtonText, width: 2),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      onPressed: requesting
          ? null
          : allPermissionsGranted
              ? () async {
                  setState(() => requesting = true);
                  if (mounted) {
                    Navigator.of(context).pushAndRemoveUntil(HomePage.route(), (route) => false);
                  }
                  if (mounted) setState(() => requesting = false);
                }
              : openAppSettings,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            requesting
                ? 'Requesting Permissions...'
                : allPermissionsGranted
                    ? 'Continue'
                    : 'Open Settings',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              fontFamily: 'Effra',
              color: Colors.black,
            ),
          ),
          if (!requesting) ...[
            const SizedBox(width: 8),
            Icon(
              allPermissionsGranted ? Icons.arrow_forward : Icons.settings,
              size: 20,
              color: Colors.black,
            ),
          ]
        ],
      ),
    );
  }

  Future<bool> requestPermission(BuildContext context) async {
    final permissions = [
      Permission.locationWhenInUse,
      Permission.camera,
      if (Platform.isIOS) Permission.photosAddOnly,
    ];

    final statuses = await permissions.request();
    bool allGranted = true;
    bool permanentlyDeniedFlag = false;

    statuses.forEach((permission, status) {
      if (permission == Permission.locationWhenInUse) {
        locationAllowed = status.isGranted;
      } else if (permission == Permission.camera) {
        cameraAllowed = status.isGranted;
      } else if (permission == Permission.photosAddOnly) {
        photosAllowed = status.isGranted;
      }

      if (!status.isGranted) allGranted = false;

      if (status.isPermanentlyDenied) permanentlyDeniedFlag = true;
    });

    setState(() {
      permanentlyDenied = permanentlyDeniedFlag;
    });

    return allGranted;
  }
}
