part of 'pending_items_cubit.dart';

class PendingItems extends Equatable {
  final int pendingPhotos;

  const PendingItems({
    required this.pendingPhotos,
  });

  @override
  List<Object> get props => [pendingPhotos];
}

class PendingItemsUploading extends PendingItems {
  const PendingItemsUploading({
    required super.pendingPhotos,
  });
}
