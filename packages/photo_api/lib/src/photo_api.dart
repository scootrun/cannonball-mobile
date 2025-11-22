import 'package:photo_api/photo_api.dart';

/// {@template photo_api}
/// A repository which handles photo related requests
/// {@endtemplate}
abstract class PhotoApi {
  /// {@macro photo_api}
  const PhotoApi();

  ///
  Future<List<PhotoCheckin>> getPendingPhotos(int uid);

  ///
  Future<int> savePhoto(PhotoCheckin photo, int uid);

  ///
  Future<bool> deletePhoto(PhotoCheckin photo, int uid);

  ///
  Future<bool> deleteMany(List<int> ids, int uid);

  ///
  Future<int> getPendingCount();

  ///
  Future<void> markInProgress(int id, int uid, int progress);
}
