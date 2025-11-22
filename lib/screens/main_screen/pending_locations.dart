import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:scbr/services/connectivity_service.dart';
import 'package:scbr/core/theme/app_colors.dart';
import 'package:flutter/cupertino.dart';

class UploadPendingIcon extends StatelessWidget {
  const UploadPendingIcon({
    super.key,
    required this.isUploading,
  });

  final bool isUploading;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConnectivityCubit, ConnectivityState>(
      builder: (context, connectivityState) {
        return _buildIcon(context, connectivityState);
      },
    );
  }

  Widget _buildIcon(BuildContext context, ConnectivityState connectivityState) {
    if (isUploading) {
      return const CircularProgressIndicator(
        color: Colors.white,
        strokeWidth: 4,
        strokeCap: StrokeCap.round,
        backgroundColor: AppColors.error,
      );
    }

    // Choose icon based on connection state
    if (!connectivityState.isConnected) {
      return Icon(
        CupertinoIcons.exclamationmark_circle,
        size: MediaQuery.of(context).size.height < 700 ? 28 : 36,
        color: AppColors.error,
      );
    }

    // Connected state icons
    switch (connectivityState.type) {
      case ConnectivityType.wifi:
      case ConnectivityType.cellular:
      case ConnectivityType.none:
        return Icon(
          CupertinoIcons.refresh_circled, // Cloud w/ Up Arrow
          size: MediaQuery.of(context).size.height < 700 ? 28 : 36,
          color: AppColors.error,
        );
    }
  }
}
