import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart';
import 'package:photo_api/photo_api.dart';
import 'package:sqflite/sqflite.dart';

/// {@template sqlite_photo_api}
/// SQLite implementation of photo API
/// {@endtemplate}
class SqlitePhotoApi extends PhotoApi {
  /// {@macro sqlite_photo_api}
  SqlitePhotoApi();

  late Database _db;

  static const _table = 'photos_2125';

  ///
  Future<void> init() async {
    final info = await PackageInfo.fromPlatform();
    _db = await openDatabase(
      join(await getDatabasesPath(), 'photo_database.db'),
      version: int.parse(info.buildNumber),
      onCreate: (db, version) {
        db
          ..execute('DROP TABLE IF EXISTS $_table')
          ..execute(
            '''
CREATE TABLE $_table (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    uid INTEGER,
    path TEXT,
    type TEXT,
    latitude DOUBLE,
    longitude DOUBLE,
    timestamp_utc TEXT,
    in_progress INTEGER
)''',
          );
      },
      onUpgrade: (db, oldVersion, newVersion) {
        db
          ..execute('DROP TABLE IF EXISTS $_table')
          ..execute(
            '''
CREATE TABLE $_table (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    uid INTEGER,
    path TEXT,
    type TEXT,
    latitude DOUBLE,
    longitude DOUBLE,
    timestamp_utc TEXT,
    in_progress INTEGER
)''',
          );
      },
      onDowngrade: (db, oldVersion, newVersion) {
        db
          ..execute('DROP TABLE IF EXISTS $_table')
          ..execute(
            '''
CREATE TABLE $_table (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    uid INTEGER,
    path TEXT,
    type TEXT,
    latitude DOUBLE,
    longitude DOUBLE,
    timestamp_utc TEXT,
    in_progress INTEGER
)''',
          );
      },
    );
  }

  @override
  Future<bool> deleteMany(List<int> ids, int uid) async {
    return await _db.delete(
          _table,
          where:
              'id IN (${List.filled(ids.length, '?').join(',')}) AND uid = ?',
          whereArgs: [
            ...ids,
            uid,
          ],
        ) >
        0;
  }

  @override
  Future<bool> deletePhoto(PhotoCheckin photo, int uid) async {
    return await _db.delete(
          _table,
          where: 'id = ? AND uid = ?',
          whereArgs: [
            photo.id,
            uid,
          ],
        ) >
        0;
  }

  @override
  Future<List<PhotoCheckin>> getPendingPhotos(int uid) async {
    final List<Map<String, dynamic>> photos = await _db.query(
      _table,
      orderBy: 'type ASC',
      where: 'uid = ? and in_progress = 0',
      whereArgs: [
        uid,
      ],
    );

    return photos
        .map(
          (e) => PhotoCheckin(
            id: e['id'] as int,
            path: e['path'] as String,
            latitude: e['latitude'] as double,
            longitude: e['longitude'] as double,
            timestamp: DateTime.parse(e['timestamp_utc'] as String),
            type: e['type'] as String,
          ),
        )
        .toList();
  }

  @override
  Future<int> savePhoto(PhotoCheckin photo, int uid) async {
    return _db.insert(
      _table,
      <String, dynamic>{
        'uid': uid,
        'path': photo.path,
        'latitude': photo.latitude,
        'longitude': photo.longitude,
        'timestamp_utc': photo.timestamp.toUtc().toIso8601String(),
        'type': photo.type,
        'in_progress': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<int> getPendingCount() async {
    try {
      final count = Sqflite.firstIntValue(
        await _db.rawQuery(
          'SELECT COUNT(*) AS total FROM $_table WHERE in_progress = 0',
        ),
      );

      return Future.value(count);
    } on DatabaseException catch (_) {
      await _createDB();
      return 0;
    }
  }

  Future<void> _createDB() async {
    await _db.execute('''
CREATE TABLE IF NOT EXISTS $_table (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    uid INTEGER,
    path TEXT,
    type TEXT,
    latitude DOUBLE,
    longitude DOUBLE,
    timestamp_utc TEXT,
    in_progress INTEGER
)''');
  }

  @override
  Future<void> markInProgress(int id, int uid, int progress) async {
    await _db.update(
      _table,
      {'in_progress': progress},
      where: 'id = ? and uid = ?',
      whereArgs: [id, uid],
    );
  }
}
