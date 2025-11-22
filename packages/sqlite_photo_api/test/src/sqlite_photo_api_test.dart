// ignore_for_file: prefer_const_constructors
import 'package:sqlite_photo_api/sqlite_photo_api.dart';
import 'package:test/test.dart';

void main() {
  group('SqlitePhotoApi', () {
    test('can be instantiated', () {
      expect(SqlitePhotoApi(), isNotNull);
    });
  });
}
