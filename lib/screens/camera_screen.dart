import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dialogs/flutter_dialogs.dart';
import 'package:native_device_orientation/native_device_orientation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:scbr/cubits/camera_cubit.dart';
import 'package:scbr/screens/preview_screen.dart';
import 'package:scbr/blocs/authentication_bloc.dart';
import 'package:scbr/screens/home_screen.dart';
import 'package:scbr/main.dart';

final imagePreset = Platform.isAndroid ? ImageFormatGroup.jpeg : ImageFormatGroup.bgra8888;
const cameraPreset = ResolutionPreset.veryHigh;

class CameraScreen extends StatelessWidget {
  const CameraScreen({required this.type, super.key});
  final String type;
  static Route route(String type) {
    return MaterialPageRoute<void>(builder: (_) => CameraScreen(type: type));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(child: Preview(type: type));
  }
}

class Preview extends StatefulWidget {
  const Preview({
    required this.type,
    super.key,
  });

  final String type;

  @override
  State<Preview> createState() => _PreviewState();
}

class _PreviewState extends State<Preview> with WidgetsBindingObserver, TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  CameraController? _controller;
  late Future<void> _initializeController;
  int _currentLens = 0;
  CameraDescription _selectedCamera = cameras[0];

  late StreamSubscription<NativeDeviceOrientation> _orientation;
  DeviceOrientation _actualOrientation = DeviceOrientation.portraitUp;
  DeviceOrientation _currentOrientation = DeviceOrientation.portraitUp;

  late final AnimationController _turnCtrl = AnimationController(
    duration: const Duration(milliseconds: 200),
    vsync: this,
  );
  late Animation<double> _turnAnimation;

  Timer? _debounce;

  void setRotation(int radians, double curent) {
    double angle = radians * pi / 180;
    _turnAnimation = Tween<double>(begin: curent, end: angle).animate(_turnCtrl);
  }

  Future<void> onNewCameraSelected(CameraDescription cameraDescription) async {
    final CameraController? oldController = _controller;
    if (oldController != null) {
      _controller = null;
      await oldController.dispose();
    }

    _selectedCamera = cameraDescription;
    _currentLens = _currentLens == 0 ? 1 : 0;

    final ctrl = CameraController(
      cameraDescription,
      cameraPreset,
      imageFormatGroup: imagePreset,
      enableAudio: false,
    );

    _controller = ctrl;
    _initializeController = ctrl.initialize();

    await _initializeController;
    await _controller!.lockCaptureOrientation(DeviceOrientation.portraitUp);

    ctrl.addListener(() {
      if (mounted) setState(() {});
    });

    try {
      await _initializeController;
    } on CameraException catch (_) {}

    if (mounted) {
      setState(() {});
    }
  }

  int _getNewRotation(DeviceOrientation oldD, DeviceOrientation newD) {
    if (oldD == DeviceOrientation.portraitUp && newD == DeviceOrientation.landscapeLeft) {
      return 90;
    }

    if (oldD == DeviceOrientation.portraitUp && newD == DeviceOrientation.landscapeRight) {
      return -90;
    }

    if (oldD == DeviceOrientation.landscapeLeft && newD == DeviceOrientation.portraitUp) {
      return 90;
    }

    if (oldD == DeviceOrientation.landscapeRight && newD == DeviceOrientation.portraitUp) {
      return -90;
    }

    if (oldD == DeviceOrientation.landscapeLeft && newD == DeviceOrientation.landscapeRight) {
      return 180;
    }

    if (oldD == DeviceOrientation.landscapeRight && newD == DeviceOrientation.landscapeLeft) {
      return -180;
    }

    return 0;
  }

  @override
  void initState() {
    setRotation(0, 0.0);

    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.bottom]);

    onNewCameraSelected(_selectedCamera);

    _orientation =
        NativeDeviceOrientationCommunicator().onOrientationChanged(useSensor: true).listen(_onRotationChanged);
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );

    _animation = Tween(
      begin: 1.0,
      end: 0.0,
    ).animate(_animationController);

    super.initState();
  }

  void _onRotationChanged(event) {
    _actualOrientation = getOrientation(event);

    if (_debounce?.isActive ?? false) {
      _debounce?.cancel();
    }

    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (_currentOrientation != _actualOrientation) {
        final newRot = _getNewRotation(_currentOrientation, _actualOrientation);
        final cur = _turnAnimation.value;
        if (cur == 0) {
          setRotation(newRot, cur);
        } else {
          setRotation((cur * (180 / pi)).toInt() - newRot, cur);
        }
        _turnCtrl.forward(from: 0);

        _currentOrientation = _actualOrientation;
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _orientation.cancel();
    _controller?.dispose();
    _animationController.dispose();
    _turnCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? cameraController = _controller;

    // App state changed before we got the chance to initialize.
    if (cameraController == null || !cameraController.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      cameraController.dispose();
    } else if (state == AppLifecycleState.resumed) {
      onNewCameraSelected(cameraController.description);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CameraCubit, CameraState>(
      listener: (context, state) {
        if (state is CameraPermissionDenied) {
          showPlatformDialog(
              context: context,
              builder: (context) {
                return PopScope(
                  canPop: false,
                  child: BasicDialogAlert(
                    title: const Text('Whoops'),
                    content: const Text(
                      'You need to allow the app to use the camera in order to take photos',
                    ),
                    actions: [
                      BasicDialogAction(
                        title: const Text('App Setting'),
                        onPressed: () {
                          openAppSettings();
                        },
                      ),
                    ],
                  ),
                );
              });
          return;
        }

        if (state is CameraGalleryPermissionDenied) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Photos won\'t be saved to gallery. Enable access in Settings to save photos.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontFamily: 'Effra',
                ),
              ),
              duration: Duration(seconds: 3),
              backgroundColor: Colors.orange,
            ),
          );
        }

        if (state is CameraPictureProcessing) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              showPlatformDialog(
                context: context,
                builder: (context) {
                  return PopScope(
                    canPop: false,
                    child: BasicDialogAlert(
                      title: const Text(
                        'Processing',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Effra',
                        ),
                      ),
                      content: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'One moment please while we process your photo.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontFamily: 'Effra',
                            ),
                          ),
                          SizedBox(height: 20),
                          CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }
          });
          return;
        }

        if (state is CameraPictureTaken) {
          // Close loading dialog if it's open
          if (context.mounted) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }

          Navigator.of(context).pushAndRemoveUntil(
            PreviewScreen.route(state.imagePath, widget.type),
            (route) => false,
          );
          return;
        }
      },
      child: SafeArea(
        child: FutureBuilder<void>(
          future: _initializeController,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done || !_controller!.value.isInitialized) {
              return const SizedBox.expand();
            }

            return Material(
              child: FadeTransition(
                opacity: _animation,
                child: AspectRatio(
                  aspectRatio: _controller!.value.aspectRatio,
                  child: Container(
                    color: Colors.black,
                    child: Center(
                      child: _buildPreview(
                        context,
                        _selectedCamera.lensDirection,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  CameraPreview _buildPreview(
    BuildContext context,
    CameraLensDirection desc,
  ) {
    return CameraPreview(
      _controller!,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            height: 130,
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(128),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _buttons(context),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buttons(BuildContext context) {
    return [
      AnimatedBuilder(
        animation: _turnAnimation,
        child: IconButton(
          onPressed: () async {
            Navigator.of(context).pushAndRemoveUntil(
              HomePage.route(),
              (route) => false,
            );
          },
          icon: const Icon(
            CupertinoIcons.xmark_circle,
          ),
          iconSize: 50,
        ),
        builder: (context, child) {
          return Transform.rotate(
            angle: _turnAnimation.value,
            child: child,
          );
        },
      ),
      AnimatedBuilder(
        animation: _turnAnimation,
        child: IconButton(
          onPressed: () {
            if (!_controller!.value.isTakingPicture) {
              _takeCheckinPicture(context); // Add this line to reference the method
            }
          },
          icon: const Icon(
            CupertinoIcons.camera_circle_fill,
            color: Colors.white,
          ),
          iconSize: 70,
        ),
        builder: (context, child) {
          return Transform.rotate(
            angle: _turnAnimation.value,
            child: child,
          );
        },
      ),
      AnimatedBuilder(
        animation: _turnAnimation,
        child: IconButton(
          onPressed: () {
            if (cameras.length == 1) {
              return;
            }
            onNewCameraSelected(cameras[_currentLens]);
          },
          icon: const Icon(
            CupertinoIcons.switch_camera_solid,
          ),
          iconSize: 50,
        ),
        builder: (context, child) {
          return Transform.rotate(
            angle: _turnAnimation.value,
            child: child,
          );
        },
      ),
    ];
  }

  Future<void> _takeCheckinPicture(BuildContext context) async {
    HapticFeedback.heavyImpact();
    _animationController.animateBack(1.0).whenCompleteOrCancel(() {
      _animationController.animateBack(0.0);
    });

    final cub = context.read<CameraCubit>();
    final usr = context.read<AuthenticationBloc>().state.user;
    await _initializeController;

    _controller!.takePicture().then((image) {
      cub.processImage(image, usr, _actualOrientation, _selectedCamera.lensDirection, widget.type);
    });
  }
}

DeviceOrientation getOrientation(NativeDeviceOrientation event) {
  switch (event) {
    case NativeDeviceOrientation.portraitUp:
    case NativeDeviceOrientation.unknown:
      return DeviceOrientation.portraitUp;

    case NativeDeviceOrientation.landscapeLeft:
      return DeviceOrientation.landscapeLeft;

    case NativeDeviceOrientation.landscapeRight:
      return DeviceOrientation.landscapeRight;
    default:
      return DeviceOrientation.portraitUp;
  }
}
