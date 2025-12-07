import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/core/database/daos/routine_dao.dart';

part 'routine_detail_event.dart';
part 'routine_detail_state.dart';

class RoutineDetailBloc extends Bloc<RoutineDetailEvent, RoutineDetailState> {
  RoutineDetailBloc({
    required RoutineDao routineDao,
  })  : _routineDao = routineDao,
        super(const RoutineDetailState.initial()) {
    on<RoutineDetailRequested>(_onRequested);
  }

  final RoutineDao _routineDao;

  Future<void> _onRequested(
    RoutineDetailRequested event,
    Emitter<RoutineDetailState> emit,
  ) async {
    emit(state.copyWith(status: RoutineDetailStatus.loading));
    try {
      final data = await _routineDao.getRoutine(event.id);
      if (data == null) {
        emit(
          state.copyWith(
            status: RoutineDetailStatus.failure,
            errorMessage: 'Routine not found',
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: RoutineDetailStatus.success,
            routine: data,
          ),
        );
      }
    } catch (error) {
      emit(
        state.copyWith(
          status: RoutineDetailStatus.failure,
          errorMessage: error.toString(),
        ),
      );
    }
  }
}
