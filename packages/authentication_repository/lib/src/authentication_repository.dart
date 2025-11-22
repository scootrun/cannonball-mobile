import 'dart:async';
import 'dart:io';
import 'package:user_repository/user_repository.dart';

/// Base API URL for authentication endpoints
const apiUrl = "https://scootercannonball.com/api/user";

/// Represents the different states of user authentication
enum AuthenticationStatus {
  /// Initial state when authentication status is not yet determined
  unknown,

  /// User is successfully authenticated
  authenticated,

  /// User is not authenticated
  unauthenticated,

  /// Authentication data is being refreshed
  refreshing,

  /// Authentication data has been successfully refreshed
  refreshed
}

/// Repository handling user authentication state and operations
class AuthenticationRepository {
  final _controller = StreamController<AuthenticationStatus>();
  final _userRepository = UserRepository();

  /// Stream of authentication status updates
  Stream<AuthenticationStatus> get status async* {
    final user = await getLoggedInUser();
    yield user != null
        ? AuthenticationStatus.authenticated
        : AuthenticationStatus.unauthenticated;
    yield* _controller.stream;
  }

  /// Attempts to log in a user with the provided credentials
  ///
  /// Throws [SocketException] if login fails
  Future<void> logIn({
    required String username,
    required String password,
  }) async {
    final user = await _userRepository.logIn(username, password);

    if (user == null) {
      _controller.add(AuthenticationStatus.unauthenticated);
      throw const SocketException("Login Failed");
    }

    _controller.add(AuthenticationStatus.authenticated);
  }

  /// Logs out the current user and updates authentication status
  Future<void> logOut() async {
    await _userRepository.logOut();
    _controller.add(AuthenticationStatus.unauthenticated);
  }

  /// Retrieves the currently logged-in user if any
  Future<User?> getLoggedInUser() async {
    return _userRepository.getUser();
  }

  /// Closes the authentication status stream controller
  void dispose() => _controller.close();

  /// Adds a new authentication status to the stream
  void add(AuthenticationStatus status) => _controller.add(status);

  /// Refreshes the current user's profile information
  ///
  /// Returns a success message or null if refresh fails
  Future<String?> refresh() async {
    _controller.add(AuthenticationStatus.refreshing);
    final result = await _userRepository.refresh();
    _controller.add(AuthenticationStatus.refreshed);
    return result;
  }

  /// Refreshes the current user's scorecard information
  ///
  /// Returns true if successful, false otherwise
  Future<bool> refreshScorecard() async {
    final res = await _userRepository.refreshScorecard();
    if (res) {
      _controller.add(AuthenticationStatus.refreshed);
    }
    return res;
  }
}
