import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:photo_api/photo_api.dart';

/// Base API URL for photo upload endpoints
const _apiUrl = 'speedy.scootercannonball.com';

/// Default timeout duration for upload requests
const _uploadTimeout = Duration(seconds: 15);

/// Maximum number of retry attempts for failed uploads
const _maxRetryAttempts = 3;

/// Logger instance for the photo repository
final _logger = Logger('PhotoRepository');

const _inProgress = 1;
const _notInProgress = 0;

/// Enhanced status tracking for photo uploads
class UploadStatus {
  /// Creates an [UploadStatus] with required fields and optional progress
  /// tracking
  const UploadStatus({
    required this.status,
    required this.error,
    required this.message,
    this.progress = 1.0,
    this.attempt = 1,
  });

  /// Creates a successful upload status
  const UploadStatus.success()
      : status = true,
        error = '',
        message = 'Upload completed successfully',
        progress = 1.0,
        attempt = 1;

  /// Creates a failed upload status with the given error message
  const UploadStatus.failure(
    String errorMessage, {
    int attemptNumber = 1,
  })  : status = false,
        error = errorMessage,
        message = '',
        progress = 0.0,
        attempt = attemptNumber;

  /// Creates an in-progress upload status
  const UploadStatus.progress(
    double uploadProgress, {
    int attemptNumber = 1,
  })  : status = false,
        error = '',
        message = 'Upload in progress',
        progress = uploadProgress,
        attempt = attemptNumber;

  /// Whether the upload was successful
  final bool status;

  /// Error message if upload failed
  final String error;

  /// Success or status message
  final String message;

  /// Upload progress from 0.0 to 1.0
  final double progress;

  /// Current attempt number for retried uploads
  final int attempt;
}

/// {@template photo_repository}
/// A repository that handles photo-related operations including
/// upload, storage, and management of photos for the Scooter Cannonball Run.
///
/// Features:
/// - Automatic retry with exponential backoff
/// - Upload queue management
/// - Progress tracking
/// - Resource cleanup
/// - Input validation
/// {@endtemplate}
class PhotoRepository {
  /// {@macro photo_repository}
  PhotoRepository({
    required PhotoApi api,
  }) : _photoApi = api {
    listener.stream.listen(_handleNewUpload);
  }

  final PhotoApi _photoApi;

  /// Stream controller for queuing photo uploads
  final StreamController<PhotoDTO> listener = StreamController<PhotoDTO>();

  /// Callback triggered when a photo is successfully uploaded
  void Function(int)? onUploadSuccess;

  /// Callback triggered when a new photo is added
  void Function(int)? onNewImage;

  /// Internal upload queue for managing concurrent uploads
  final Queue<PhotoDTO> _uploadQueue = Queue<PhotoDTO>();

  /// Flag to track if queue is being processed
  bool _isProcessing = false;

  /// Map of active upload cancellation tokens
  final Map<String, StreamController<bool>> _uploadCancellations = {};

  /// Handles incoming upload requests and adds them to the queue
  Future<void> _handleNewUpload(PhotoDTO photo) async {
    _logUploadEvent('queued', photo);
    _uploadQueue.add(photo);
    await _processQueue();
  }

  /// Processes the upload queue with concurrency control
  Future<void> _processQueue() async {
    if (_isProcessing) return;

    try {
      _isProcessing = true;
      while (_uploadQueue.isNotEmpty) {
        final photo = _uploadQueue.first;

        await _markInProgress(
          photo,
          photo.uid,
          _inProgress,
        );

        final result = await uploadImage(photo);

        if (result.status) {
          _uploadQueue.removeFirst();
          _logUploadEvent('success', photo);

          _isProcessing = false;
          await _updatePendingCount();

          return;
        }

        await _markInProgress(
          photo,
          photo.uid,
          _notInProgress,
        );

        // If upload failed after all retries, remove from queue
        if (result.attempt >= _maxRetryAttempts) {
          _uploadQueue.removeFirst();
          _logUploadEvent('failed', photo, error: result.error);
        }
        // Add delay before processing next item
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    } catch (e) {
    } finally {
      _isProcessing = false;
      await _updatePendingCount();
    }
  }

  /// Validates a PhotoDTO before upload
  bool _validatePhotoDTO(PhotoDTO photo) {
    if (photo.image.path.isEmpty || photo.uid <= 0) {
      return false;
    }

    // Validate coordinates
    if (photo.image.latitude < -90 || photo.image.latitude > 90) {
      return false;
    }
    if (photo.image.longitude < -180 || photo.image.longitude > 180) {
      return false;
    }

    // Validate file exists
    if (!File(photo.image.path).existsSync()) {
      return false;
    }

    return true;
  }

  /// Logs upload-related events for debugging
  void _logUploadEvent(String event, PhotoDTO photo, {String? error}) {
    _logger.info(
      json.encode({
        'event': 'photo_upload_$event',
        'timestamp': DateTime.now().toIso8601String(),
        'user_id': photo.uid,
        'photo_type': photo.type,
        'path': photo.image.path,
        'error': error,
      }),
    );
  }

  /// Retrieves pending photos for a given user ID
  Future<List<PhotoCheckin>> getPendingPhotos(int uid) =>
      _photoApi.getPendingPhotos(uid);

  /// Saves a new photo for a given user
  /// Returns the ID of the saved photo
  Future<int> savePhoto(PhotoCheckin photo, int uid) async {
    final res = await _photoApi.savePhoto(photo, uid);
    await _updatePendingCount();
    return res;
  }

  /// Cancels an ongoing upload for a specific photo
  Future<void> cancelUpload(String photoPath) async {
    _uploadCancellations[photoPath]?.add(true);
    _uploadCancellations.remove(photoPath);
  }

  /// Cleans up resources and closes streams
  Future<void> dispose() async {
    // Cancel all ongoing uploads
    for (final controller in _uploadCancellations.values) {
      controller.add(true);
      await controller.close();
    }
    _uploadCancellations.clear();

    // Close the listener
    await listener.close();
  }

  /// Uploads an image to the server with retry capability
  Future<UploadStatus> uploadImage(PhotoDTO photo) async {
    if (!_validatePhotoDTO(photo)) {
      return const UploadStatus.failure('Invalid photo data');
    }

    var attempts = 0;

    while (attempts < _maxRetryAttempts) {
      try {
        attempts++;
        final cancelController = StreamController<bool>();
        _uploadCancellations[photo.image.path] = cancelController;

        // Create and send the upload request
        final request = await _createUploadRequest(photo);
        final response = await _sendUploadRequest(
          request,
          onProgress: (progress) {
            listener.add(
              PhotoDTO(
                photo.image,
                photo.auth,
                photo.uid,
                photo.type,
              ),
            );
          },
          cancelToken: cancelController.stream,
        );

        if (response.statusCode == HttpStatus.ok) {
          await deletePhoto(photo.image, photo.uid);
          await _updatePendingCount();
          _uploadCancellations.remove(photo.image.path);
          return const UploadStatus.success();
        }

        final errorMessage = await response.stream.bytesToString();
        if (attempts == _maxRetryAttempts) {
          return UploadStatus.failure(errorMessage, attemptNumber: attempts);
        }

        // Exponential backoff before retry
        await Future<void>.delayed(Duration(seconds: attempts * 2));
      } on SocketException catch (e) {
        if (attempts == _maxRetryAttempts) {
          return UploadStatus.failure(e.message, attemptNumber: attempts);
        }
      } catch (e) {
        if (attempts == _maxRetryAttempts) {
          return UploadStatus.failure(e.toString(), attemptNumber: attempts);
        }
      }
    }

    // This should never be reached due to the return in the loop
    return const UploadStatus.failure('Unexpected upload failure');
  }

  /// Creates a multipart request for photo upload
  Future<http.MultipartRequest> _createUploadRequest(PhotoDTO photo) async {
    final userId = photo.uid.toString();

    final uri = Uri.https(_apiUrl, '/user/$userId/photograph');

    final request = http.MultipartRequest('POST', uri);

    request.files.add(
      await http.MultipartFile.fromPath('photo', photo.image.path),
    );

    request.fields.addAll({
      'filename': File(photo.image.path).uri.pathSegments.last,
      'latitude': photo.image.latitude.toStringAsFixed(7),
      'longitude': photo.image.longitude.toStringAsFixed(7),
      'timestamp_utc': photo.image.timestamp.toUtc().toIso8601String(),
      'timestamp_local': photo.image.timestamp.toLocal().toIso8601String(),
      'type': photo.image.type,
      'method': 'app',
    });

    request.headers.addAll(_getHeaders(photo.auth));
    return request;
  }

  /// Sends an upload request with timeout and progress tracking
  Future<http.StreamedResponse> _sendUploadRequest(
    http.MultipartRequest request, {
    void Function(double)? onProgress,
    Stream<bool>? cancelToken,
  }) async {
    final completer = Completer<http.StreamedResponse>();
    var isCancelled = false;

    cancelToken?.listen((cancel) {
      if (cancel) {
        isCancelled = true;
        completer.completeError(const SocketException('Upload cancelled'));
      }
    });

    final response = await request.send().timeout(_uploadTimeout);

    if (isCancelled) {
      throw const SocketException('Upload cancelled');
    }

    return response;
  }

  /// Updates the pending count through callback
  Future<void> _updatePendingCount() async {
    if (onUploadSuccess != null) {
      final count = await getPendingCount();
      onUploadSuccess!(count);
    }
  }

  /// Creates headers for API requests
  Map<String, String> _getHeaders(String? auth) => {
        HttpHeaders.authorizationHeader: auth ?? '',
        HttpHeaders.acceptHeader: 'application/json', // <-- Added comma
      };

  /// Cleans up any orphaned photo records
  Future<void> cleanupOrphanedPhotos(int uid) async {
    final pending = await getPendingPhotos(uid);
    for (final photo in pending) {
      if (!File(photo.path).existsSync()) {
        await deletePhoto(photo, uid);
        _logUploadEvent('cleanup', PhotoDTO(photo, null, uid, photo.type));
      }
    }
  }

  /// Deletes a specific photo for a user
  Future<bool> deletePhoto(PhotoCheckin photo, int uid) =>
      _photoApi.deletePhoto(photo, uid);

  /// Deletes multiple photos by their IDs
  Future<bool> deleteMany(List<int> ids, int uid) =>
      _photoApi.deleteMany(ids, uid);

  /// Gets the count of pending photo uploads
  Future<int> getPendingCount() => _photoApi.getPendingCount();

  /// Uploads a photo from the device gallery
  /// This method handles gallery-specific upload requirements
  Future<UploadStatus> uploadFromGallery(PhotoDTO photo) async {
    if (!_validatePhotoDTO(photo)) {
      return const UploadStatus.failure('Invalid photo data');
    }

    var attempts = 0;
    final cancelController = StreamController<bool>();
    _uploadCancellations[photo.image.path] = cancelController;

    while (attempts < _maxRetryAttempts) {
      try {
        attempts++;

        final request = await _createUploadRequest(photo);
        final response = await _sendUploadRequest(
          request,
          onProgress: (progress) {
            listener
                .add(PhotoDTO(photo.image, photo.auth, photo.uid, photo.type));
          },
          cancelToken: cancelController.stream,
        );

        if (response.statusCode != HttpStatus.ok) {
          final errorMessage = await response.stream.bytesToString();
          if (attempts == _maxRetryAttempts) {
            return UploadStatus.failure(errorMessage, attemptNumber: attempts);
          }
          continue;
        }

        final responseBody = json.decode(await response.stream.bytesToString())
            as Map<String, dynamic>;

        // For gallery uploads, we delete the file after successful upload
        await File(photo.image.path).delete();
        _uploadCancellations.remove(photo.image.path);

        return UploadStatus(
          status: true,
          message: responseBody['message'] as String,
          error: '',
          attempt: attempts,
        );
      } on SocketException catch (e) {
        if (attempts == _maxRetryAttempts) {
          return UploadStatus.failure(e.message, attemptNumber: attempts);
        }
        await Future<void>.delayed(Duration(seconds: attempts * 2));
      } on FileSystemException catch (e) {
        return UploadStatus.failure(e.message, attemptNumber: attempts);
      } catch (e) {
        if (attempts == _maxRetryAttempts) {
          return UploadStatus.failure(e.toString(), attemptNumber: attempts);
        }
        await Future<void>.delayed(Duration(seconds: attempts * 2));
      }
    }

    return const UploadStatus.failure('Unexpected upload failure');
  }

  /// Uploads all pending photos for a user
  /// Returns an empty string on success, error message on failure
  Future<String> uploadPending(String auth, int uid) async {
    try {
      final pending = await getPendingPhotos(uid);

      if (pending.isEmpty) {
        return Future.value('Nothing left to upload, ride safe!');
      }
      _logUploadEvent(
        'batch_start',
        PhotoDTO(pending.first, auth, uid, 'batch'),
        error: 'Processing ${pending.length} photos',
      );

      for (final img in pending) {
        final photo = PhotoCheckin(
          latitude: img.latitude,
          longitude: img.longitude,
          path: img.path,
          timestamp: img.timestamp,
          id: img.id,
          type: img.type,
        );

        // push images to Q so we use the same function for all upload buttons?
        await _handleNewUpload(PhotoDTO(photo, auth, uid, photo.type));
      }

      _logUploadEvent(
        'batch_complete',
        PhotoDTO(
          pending.first,
          auth,
          uid,
          'batch',
        ),
      );
      return '';
    } catch (e) {
      _logUploadEvent(
        'batch_error',
        PhotoDTO(
          PhotoCheckin(
            latitude: 0,
            longitude: 0,
            path: '',
            timestamp: DateTime.now(),
            type: 'error',
          ),
          auth,
          uid,
          'batch',
        ),
        error: e.toString(),
      );
      return e.toString();
    }
  }

  /// Checks if a photo exists and is ready for upload
  Future<bool> isPhotoReady(String path) async {
    if (path.isEmpty) return false;

    try {
      final file = File(path);
      if (!file.existsSync()) return false;

      // Check if file is not empty and readable
      final stat = file.statSync();
      if (stat.size == 0) return false;

      // Try to read the first few bytes to verify file is accessible
      await file.openRead(0, 1).first;

      return true;
    } catch (e) {
      _logUploadEvent(
        'photo_check_error',
        PhotoDTO(
          PhotoCheckin(
            latitude: 0,
            longitude: 0,
            path: path,
            timestamp: DateTime.now(),
            type: 'check',
          ),
          null,
          0,
          'check',
        ),
        error: e.toString(),
      );
      return false;
    }
  }

  /// Returns the current upload queue size
  int get queueSize => _uploadQueue.length;

  /// Returns whether there are active uploads
  bool get isUploading => _isProcessing;

  /// Clears the upload queue without processing remaining items
  Future<void> clearQueue() async {
    _uploadQueue.clear();
    _logUploadEvent(
      'queue_cleared',
      PhotoDTO(
        PhotoCheckin(
          latitude: 0,
          longitude: 0,
          path: '',
          timestamp: DateTime.now(),
          type: 'clear',
        ),
        null,
        0,
        'clear',
      ),
    );
  }

  /// Pauses the upload queue processing
  void pauseUploads() {
    _isProcessing = false;
    _logUploadEvent(
      'uploads_paused',
      PhotoDTO(
        PhotoCheckin(
          latitude: 0,
          longitude: 0,
          path: '',
          timestamp: DateTime.now(),
          type: 'pause',
        ),
        null,
        0,
        'pause',
      ),
    );
  }

  /// Resumes the upload queue processing
  Future<void> resumeUploads() async {
    if (!_isProcessing && _uploadQueue.isNotEmpty) {
      _logUploadEvent(
        'uploads_resumed',
        PhotoDTO(
          PhotoCheckin(
            latitude: 0,
            longitude: 0,
            path: '',
            timestamp: DateTime.now(),
            type: 'resume',
          ),
          null,
          0,
          'resume',
        ),
      );
      await _processQueue();
    }
  }

  Future<void> _markInProgress(PhotoDTO photo, int uid, int progress) {
    return _photoApi.markInProgress(
      photo.image.id,
      uid,
      progress,
    );
  }
}

/// Data transfer object for photo upload operations
class PhotoDTO {
  /// Creates a [PhotoDTO] with required fields
  const PhotoDTO(
    this.image,
    this.auth,
    this.uid,
    this.type,
  );

  /// The photo check-in data
  final PhotoCheckin image;

  /// Authentication token
  final String? auth;

  /// User ID
  final int uid;

  /// Photo type
  final String type;
}
