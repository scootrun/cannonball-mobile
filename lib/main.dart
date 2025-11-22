import 'dart:async';

import 'package:authentication_repository/authentication_repository.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:photo_repository/photo_repository.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite_photo_api/sqlite_photo_api.dart';
import 'app.dart';

List<CameraDescription> cameras = [];
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Remove the initial permission requests completely
  // We'll handle permissions in the PermissionsScreen instead

  await SentryFlutter.init(
    (options) {
      options.dsn = 'https://8a3d5c4beaa84e3c9082f9d3367d28e3@o1409045.ingest.sentry.io/6745048';
      options.tracesSampleRate = 0.2;
    },
    appRunner: () async {
      final pref = await SharedPreferences.getInstance();
      cameras = await availableCameras();
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);

      final sqlitePhotoApi = SqlitePhotoApi();
      await sqlitePhotoApi.init();

      runApp(App(
        authenticationRepository: AuthenticationRepository(),
        photoRepository: PhotoRepository(
          api: sqlitePhotoApi,
        ),
        preferences: pref,
      ));
    },
  );
}
