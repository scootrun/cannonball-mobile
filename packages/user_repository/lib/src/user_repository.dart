import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'models/user.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Storage key for persisting user data
const storageKey = "__scbr2025_user__";

/// iOS keychain account name
const iosAccountName = "scbr2025_secure_storage_service";

/// Base URLs for API endpoints
const authUrl = "https://scootercannonball.com/api/auth";
const profileUrl = "https://speedy.scootercannonball.com/user/";

/// Repository handling user authentication and profile management
class UserRepository {
  User? _user;

  final _client = http.Client();
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: true,
    ),
    iOptions: IOSOptions(
      accountName: iosAccountName,
    ),
  );

  /// Constructs the profile URI for a given user ID
  Uri getProfileURI(int userId) => Uri.parse("$profileUrl$userId/profile");

  /// Constructs the scorecard URI for a given user ID
  Uri getScorecardURI(int userId) => Uri.parse("$profileUrl$userId/scorecards");

  /// Attempts to log in a user with the given credentials
  /// Returns null if authentication fails
  Future<User?> logIn(String username, String password) async {
    final basicAuth = 'Basic ${base64.encode(utf8.encode('$username:$password'))}';

    try {
      // Get app version and build URL with version query parameter
      final packageInfo = await PackageInfo.fromPlatform();
      final version = packageInfo.version;
      final authUri = Uri.parse(authUrl).replace(queryParameters: {'version': version});
      final authResponse = await _client.get(
        authUri,
        headers: getHeaders(basicAuth),
      );

      if (authResponse.statusCode != HttpStatus.ok) return null;

      final idToken = json.decode(authResponse.body);
      if (idToken["user_id"] == null) return null;

      // Fetch user profile
      final userResponse = await _client.get(getProfileURI(idToken["user_id"]));
      if (userResponse.statusCode != HttpStatus.ok) return null;

      // Fetch scorecards
      final scorecardResponse = await _client.get(getScorecardURI(idToken["user_id"]));
      if (scorecardResponse.statusCode != HttpStatus.ok) return null;

      // Combine and process user data
      final decoded = json.decode(userResponse.body)
        ..["user_id"] = idToken["user_id"] ?? 0
        ..["access_token"] = idToken["access_token"] ?? ""
        ..["scorecards"] = json.decode(scorecardResponse.body);

      final user = User.fromJson(decoded, auth: basicAuth);

      // Validate user data
      if (user.riderNumber == 0 || user.userId == 0) return null;

      // Persist user data
      await _storage.write(
        key: storageKey,
        value: json.encode(user.toJson()),
      );

      _user = user;
      return user;
    } catch (e) {
      return null;
    }
  }

  /// Logs out the current user by clearing stored data
  Future<void> logOut() async {
    _user = null;
    await _storage.delete(key: storageKey);
  }

  /// Retrieves the current user from storage if available
  Future<User?> getUser() async {
    if (_user != null) return _user;

    final userData = await _storage.read(key: storageKey);
    if (userData == null) return null;

    _user = User.fromJson(json.decode(userData));
    return _user;
  }

  /// Constructs HTTP headers with authentication
  Map<String, String> getHeaders(String auth) => {
        HttpHeaders.authorizationHeader: auth,
        HttpHeaders.contentTypeHeader: "application/json",
        HttpHeaders.acceptHeader: "application/json"
      };

  /// Refreshes the user's profile information
  /// Returns a success message or null if refresh fails
  Future<String?> refresh() async {
    try {
      final user = await getUser();
      if (user == null) return null;

      final packageInfo = await PackageInfo.fromPlatform();
      final version = packageInfo.version;
      final profileUri = getProfileURI(user.userId).replace(queryParameters: {'version': version});
      final response = await _client.get(profileUri);
      if (response.statusCode != HttpStatus.ok) return null;

      final scorecardResponse = await _client.get(getScorecardURI(user.userId));
      if (scorecardResponse.statusCode != HttpStatus.ok) return null;

      final decoded = json.decode(response.body)
        ..["user_id"] = user.userId
        ..["access_token"] = user.accessToken
        ..["scorecards"] = json.decode(scorecardResponse.body);

      final newUser = User.fromJson(decoded, auth: user.authHeader);

      if (newUser.riderNumber == 0 || user.userId == 0) return null;

      await _storage.write(
        key: storageKey,
        value: json.encode(newUser.toJson()),
      );

      _user = newUser;
      return 'Profile Updated!';
    } catch (_) {
      return null;
    }
  }

  /// Refreshes only the user's scorecard information
  /// Returns true if successful, false otherwise
  Future<bool> refreshScorecard() async {
    try {
      final user = await getUser();
      if (user == null) return false;

      final scorecardResponse = await _client.get(getScorecardURI(user.userId));
      if (scorecardResponse.statusCode != HttpStatus.ok) return false;

      final cards = json.decode(scorecardResponse.body);
      final newList = List<Scorecard>.from(cards.map((e) => Scorecard.fromJson(e)));

      final newUser = user.copyWith(scorecard: newList);
      await _storage.write(
        key: storageKey,
        value: json.encode(newUser.toJson()),
      );

      _user = newUser;
      return true;
    } catch (e) {
      return false;
    }
  }
}
