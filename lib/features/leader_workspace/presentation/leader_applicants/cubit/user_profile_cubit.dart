
import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/leader_workspace/domain/usecases/get_user_data_usecase.dart';

part 'user_profile_state.dart';

class UserProfileCubit extends Cubit<UserProfileState> {
  final GetUserProfileUseCase _useCase;

  StreamSubscription<UserProfileModel>? _subscription;

  UserProfileCubit({
    required GetUserProfileUseCase useCase,
  })  : _useCase = useCase,
        super(const UserProfileInitial());

  Future<void> getUserProfile({
    required String userId,
  }) async {
    await _subscription?.cancel();

    if (isClosed) return;

    emit(const UserProfileLoading());

    try {
      _subscription = _useCase(
        userId: userId,
      ).listen(
        (profile) {
          if (isClosed) return;

          emit(
            UserProfileSuccess(profile: profile),
          );
        },
        onError: (error) {
          if (isClosed) return;

          emit(
            UserProfileError(
              message: error.toString(),
            ),
          );
        },
      );
    } catch (error) {
      if (isClosed) return;

      emit(
        UserProfileError(
          message: error.toString(),
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
