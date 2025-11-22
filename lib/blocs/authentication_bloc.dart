import 'dart:async';
import 'package:authentication_repository/authentication_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_background_geolocation/flutter_background_geolocation.dart'
    as bg;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:user_repository/user_repository.dart';

part 'authentication_event.dart';
part 'authentication_state.dart';

class AuthenticationBloc
    extends Bloc<AuthenticationEvent, AuthenticationState> {
  AuthenticationBloc({
    required AuthenticationRepository authenticationRepository,
  })  : _authenticationRepository = authenticationRepository,
        super(const AuthenticationState.unknown()) {
    on<AuthenticationStatusChanged>(_onAuthenticationStatusChanged);
    on<AuthenticationLogoutRequested>(_onAuthenticationLogoutRequested);
    on<AuthenticationRefreshRequested>(_onAuthenticationRefreshRequested);
    _authenticationStatusSubscription = _authenticationRepository.status.listen(
      (status) => add(AuthenticationStatusChanged(status)),
    );
  }

  final AuthenticationRepository _authenticationRepository;
  late StreamSubscription<AuthenticationStatus>
      _authenticationStatusSubscription;

  @override
  Future<void> close() async {
    await _authenticationStatusSubscription.cancel();
    _authenticationRepository.dispose();
    return super.close();
  }

  Future<void> _onAuthenticationStatusChanged(
    AuthenticationStatusChanged event,
    Emitter<AuthenticationState> emit,
  ) async {
    switch (event.status) {
      case AuthenticationStatus.unauthenticated:
        await _stopLocationServices();
        emit(const AuthenticationState.unauthenticated());
        break;
      case AuthenticationStatus.authenticated:
        await _emitAuthenticatedState(emit,
            refreshing: false, refreshed: false);
        break;
      case AuthenticationStatus.refreshing:
        await _emitAuthenticatedState(emit, refreshing: true, refreshed: false);
        break;
      case AuthenticationStatus.refreshed:
        await _emitAuthenticatedState(emit, refreshing: false, refreshed: true);
        break;
      default:
        emit(const AuthenticationState.unknown());
        break;
    }
  }

  Future<void> _stopLocationServices() async {
    await bg.BackgroundGeolocation.setConfig(bg.Config(
      locationAuthorizationRequest: 'WhenInUse',
      debug: false,
    ));
    await bg.BackgroundGeolocation.stop();
    await bg.BackgroundGeolocation.removeGeofences();
  }

  Future<void> _emitAuthenticatedState(
    Emitter<AuthenticationState> emit, {
    required bool refreshing,
    required bool refreshed,
  }) async {
    final user = await _authenticationRepository.getLoggedInUser();
    emit(AuthenticationState.authenticated(user!, refreshing, refreshed));
  }

  void _onAuthenticationLogoutRequested(
    AuthenticationLogoutRequested event,
    Emitter<AuthenticationState> emit,
  ) {
    _authenticationRepository.logOut();
  }

  Future<void> _onAuthenticationRefreshRequested(
    AuthenticationRefreshRequested event,
    Emitter<AuthenticationState> emit,
  ) async {
    await _authenticationRepository.refresh();
  }
}
