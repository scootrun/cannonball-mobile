import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Represents the type of network connection
enum ConnectivityType { wifi, cellular, none }

/// Represents the current state of network connectivity
class ConnectivityState extends Equatable {
  final ConnectivityType type;
  final bool isConnected;

  const ConnectivityState._({
    required this.type,
    required this.isConnected,
  });

  const ConnectivityState.initial()
      : this._(
          type: ConnectivityType.none,
          isConnected: false,
        );

  const ConnectivityState.connected(ConnectivityType connectionType)
      : this._(
          type: connectionType,
          isConnected: true,
        );

  const ConnectivityState.disconnected()
      : this._(
          type: ConnectivityType.none,
          isConnected: false,
        );

  @override
  List<Object?> get props => [type, isConnected];
}

/// Manages the device's connectivity state and provides updates when it changes
class ConnectivityCubit extends Cubit<ConnectivityState> {
  ConnectivityCubit({
    required Connectivity connectivity,
  })  : _connectivity = connectivity,
        super(const ConnectivityState.initial()) {
    _initializeConnectivity();
  }

  final Connectivity _connectivity;
  late final StreamSubscription<List<ConnectivityResult>> _streamSubscription;

  void _initializeConnectivity() {
    _streamSubscription =
        _connectivity.onConnectivityChanged.listen(_updateConnectionState);
    _checkInitialConnectivity();
  }

  Future<void> _checkInitialConnectivity() async {
    final connection = await _connectivity.checkConnectivity();
    _updateConnectionState(connection);
  }

  void _updateConnectionState(List<ConnectivityResult> results) {
    if (results.isEmpty || results.contains(ConnectivityResult.none)) {
      emit(const ConnectivityState.disconnected());
      return;
    }

    if (results.contains(ConnectivityResult.wifi)) {
      emit(const ConnectivityState.connected(ConnectivityType.wifi));
    } else if (results.contains(ConnectivityResult.mobile)) {
      emit(const ConnectivityState.connected(ConnectivityType.cellular));
    }
  }

  @override
  Future<void> close() async {
    await _streamSubscription.cancel();
    return super.close();
  }
}
