import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dialogs/flutter_dialogs.dart';
import 'package:scbr/cubits/camera_cubit.dart';

import 'home_screen.dart';
import 'camera_screen.dart';

class PreviewScreen extends StatelessWidget {
  final String imageFile;
  final String type;

  const PreviewScreen({required this.imageFile, required this.type, super.key});

  static Route route(String file, String type) {
    return MaterialPageRoute<void>(
        builder: (arguments) => PreviewScreen(imageFile: file, type: type));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CameraCubit, CameraState>(
      builder: (context, state) {
        if (state is CameraPictureTaken) {
          if (!context.mounted) {
            return const SizedBox.shrink();
          }

          // Schedule dialog to show after build is complete
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              showPlatformDialog(
                context: context,
                builder: (context) {
                  return PopScope(
                    canPop: true,
                    onPopInvokedWithResult: (a, b) {
                      Navigator.of(context).pushAndRemoveUntil(
                        CameraScreen.route(type),
                        (route) => false,
                      );
                    },
                    child: BasicDialogAlert(
                      title: const Text(
                        'Success',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Effra',
                        ),
                      ),
                      content: const Text(
                        'Your photo has been saved to your library and will be uploaded for review.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontFamily: 'Effra',
                        ),
                      ),
                      actions: [
                        BasicDialogAction(
                          title: const Text(
                            'Ok',
                            style: TextStyle(
                              color: Colors.white,
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).pushAndRemoveUntil(
                              HomePage.route(),
                              (route) => false,
                            );
                          },
                        ),
                      ],
                    ),
                  );
                },
              );
            }
          });

          return Scaffold(
            backgroundColor: Colors.black,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Image.file(File(state.imagePath)),
                ),
              ],
            ),
          );
        }

        return const SizedBox.expand();
      },
    );
  }
}
