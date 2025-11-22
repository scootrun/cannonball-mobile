part of 'authentication_bloc.dart';

class AuthenticationState extends Equatable {
  const AuthenticationState._({
    this.status = AuthenticationStatus.unknown,
    this.user,
    this.refreshing = false,
    this.refreshed = false,
  });

  const AuthenticationState.unknown() : this._();

  const AuthenticationState.authenticated(
    User? user,
    bool refreshing,
    bool refreshed,
  ) : this._(
          status: AuthenticationStatus.authenticated,
          user: user,
          refreshed: refreshed,
          refreshing: refreshing,
        );

  const AuthenticationState.unauthenticated()
      : this._(status: AuthenticationStatus.unauthenticated);

  final AuthenticationStatus status;
  final User? user;
  final bool refreshing;
  final bool refreshed;

  @override
  List<Object?> get props => [status, refreshing, refreshed, user];
}
