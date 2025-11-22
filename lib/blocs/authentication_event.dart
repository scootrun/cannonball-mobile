part of 'authentication_bloc.dart';

abstract class AuthenticationEvent extends Equatable {
  const AuthenticationEvent();

  @override
  List<Object> get props => [];
}

class AuthenticationStatusChanged extends AuthenticationEvent {
  const AuthenticationStatusChanged(this.status);

  final AuthenticationStatus status;

  @override
  List<Object> get props => [status];
}

class AuthenticationLogoutRequested extends AuthenticationEvent {
  const AuthenticationLogoutRequested();
}

class AuthenticationRefreshRequested extends AuthenticationEvent {
  const AuthenticationRefreshRequested();
}

class AuthenticationScorecardRefreshed extends AuthenticationEvent {
  const AuthenticationScorecardRefreshed();
}
