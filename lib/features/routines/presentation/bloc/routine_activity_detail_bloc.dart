import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/core/database/daos/routine_dao.dart';

part 'routine_activity_detail_event.dart';
part 'routine_activity_detail_state.dart';

class RoutineActivityDetailBloc
    extends Bloc<RoutineActivityDetailEvent, RoutineActivityDetailState> {
  RoutineActivityDetailBloc({required RoutineDao routineDao})
      : _routineDao = routineDao,
        super(const RoutineActivityDetailState.initial()) {
    on<RoutineActivityDetailRequested>(_onRequested);
  }

  final RoutineDao _routineDao;

  Future<void> _onRequested(
    RoutineActivityDetailRequested event,
    Emitter<RoutineActivityDetailState> emit,
  ) async {
    emit(state.copyWith(status: RoutineActivityDetailStatus.loading));
    try {
      final detail = await _routineDao.getRoutineItemDetail(
        event.routineId,
        event.itemId,
      );
      if (detail == null) {
        emit(
          state.copyWith(
            status: RoutineActivityDetailStatus.failure,
            errorMessage: 'Activity not found',
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: RoutineActivityDetailStatus.success,
            detail: detail,
          ),
        );
      }
    } catch (error) {
      emit(
        state.copyWith(
          status: RoutineActivityDetailStatus.failure,
          errorMessage: error.toString(),
        ),
      );
    }
  }
}
