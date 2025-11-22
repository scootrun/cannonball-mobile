part of 'location_cubit.dart';

enum LocationType { background, foreground }

enum BackgroundRefresh { enabled, disabled }

abstract class LocationState extends Equatable {
  const LocationState();

  @override
  List<Object?> get props => [];
}

// Keep these names to match main_screen.dart usage
class LocationStateInitial extends LocationState {}

class LocationStateRequested extends LocationState {}

class LocationStateUploaded extends LocationState {
  const LocationStateUploaded(this.response);
  final String response;

  @override
  List<Object?> get props => [response];
}

class LocationStateUploadedBackground extends LocationState {}

class LocationStateRecordedBackground extends LocationState {
  const LocationStateRecordedBackground(this.timestamp);
  final String timestamp;

  @override
  List<Object?> get props => [timestamp];
}

class LocationStateSaved extends LocationState {}

class LocationStateError extends LocationState {
  const LocationStateError(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

class LocationStateErrorNoInternet extends LocationState {}

class BackgroundRefreshEnabled extends LocationState {}

class BackgroundRefreshDisabled extends LocationState {}

class BackgroundRefreshNotAllowed extends LocationState {}

class LocationStateData extends LocationState {
  const LocationStateData({
    required this.pendingLocations,
    required this.pendingPhotos,
  });

  final int pendingLocations;
  final int pendingPhotos;

  LocationStateData copyWith({
    int? pendingLocations,
    int? pendingPhotos,
  }) {
    return LocationStateData(
      pendingLocations: pendingLocations ?? this.pendingLocations,
      pendingPhotos: pendingPhotos ?? this.pendingPhotos,
    );
  }

  @override
  List<Object?> get props => [pendingLocations, pendingPhotos];
}
