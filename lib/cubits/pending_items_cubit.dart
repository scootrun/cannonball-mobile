import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:photo_repository/photo_repository.dart';

part 'pending_items_state.dart';

class PendingItemsCubit extends Cubit<PendingItems> {
  PendingItemsCubit(this._photoRepository)
      : super(const PendingItems(
          pendingPhotos: 0,
        )) {
    _photoRepository.onUploadSuccess = (int num) {
      emit(
        PendingItemsUploading(
          pendingPhotos: num,
        ),
      );
    };
    _photoRepository.onNewImage = (int num) {
      emit(
        PendingItems(
          pendingPhotos: num,
        ),
      );
    };

    _photoRepository.getPendingCount().then(
          (value) => emit(
            PendingItems(
              pendingPhotos: value,
            ),
          ),
        );
  }

  final PhotoRepository _photoRepository;

  Future<void> loadPending() async {
    final pPhotos = await _photoRepository.getPendingCount();
    emit(PendingItems(
      pendingPhotos: pPhotos,
    ));
  }

  void uploadPending() {
    emit(PendingItemsUploading(
      pendingPhotos: state.pendingPhotos,
    ));
  }
}
