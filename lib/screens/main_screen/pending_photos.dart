import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:photo_repository/photo_repository.dart';
import 'package:scbr/screens/main_screen/pending_locations.dart';
import 'package:scbr/blocs/authentication_bloc.dart';
import 'package:scbr/cubits/pending_items_cubit.dart';
import 'package:scbr/core/theme/app_colors.dart';
import 'package:scbr/services/snackbar_service.dart';
import 'package:flutter/cupertino.dart';

class PendingPhotos extends StatefulWidget {
  const PendingPhotos({
    super.key,
  });

  @override
  State<PendingPhotos> createState() => _PendingPhotosState();
}

class _PendingPhotosState extends State<PendingPhotos> {
  bool clicked = false;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PendingItemsCubit, PendingItems>(
      builder: (context, state) {
        return InkWell(
          onTap: () async {
            if (clicked) return;
            setState(() {
              clicked = true;
            });

            if (state.pendingPhotos > 0) {
              context.read<PendingItemsCubit>().uploadPending();
              final user = context.read<AuthenticationBloc>().state.user;
              await context.read<PhotoRepository>().uploadPending(
                    user!.authHeader,
                    user.userId,
                  );
            }

            if (!context.mounted) return;

            await context.read<PendingItemsCubit>().loadPending();

            if (!context.mounted) return;

            final count = context.read<PendingItemsCubit>().state.pendingPhotos;

            if (count == 0) {
              SnackBarService.showSuccess(context, 'All Photos Uploaded');
            } else {
              SnackBarService.showWarning(context, "Photos Pending Upload: $count");
            }

            setState(() {
              clicked = false;
            });
          },
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                state.pendingPhotos > 0
                    ? UploadPendingIcon(
                        isUploading: state is PendingItemsUploading,
                      )
                    : Icon(
                        CupertinoIcons.checkmark_circle_fill,
                        size: MediaQuery.of(context).size.height < 700 ? 28 : 36,
                        color: AppColors.success,
                      ),
                SizedBox(height: MediaQuery.of(context).size.height < 700 ? 8 : 16),
                CircleAvatar(
                  backgroundColor: state.pendingPhotos == 0 ? AppColors.success : AppColors.error,
                  radius: MediaQuery.of(context).size.height < 700 ? 13 : 16,
                  child: Text(
                    state.pendingPhotos.toString(),
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: MediaQuery.of(context).size.height < 700 ? 12 : 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
