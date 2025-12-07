import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/core/database/app_database.dart';
import 'package:habit_tracker/core/database/daos/habit_dao.dart';

part 'habit_detail_event.dart';
part 'habit_detail_state.dart';

class HabitDetailBloc extends Bloc<HabitDetailEvent, HabitDetailState> {
  HabitDetailBloc({required HabitDao habitDao})
      : _habitDao = habitDao,
        super(const HabitDetailState.initial()) {
    on<HabitDetailRequested>(_onRequested);
  }

  final HabitDao _habitDao;

  Future<void> _onRequested(
    HabitDetailRequested event,
    Emitter<HabitDetailState> emit,
  ) async {
    emit(state.copyWith(status: HabitDetailStatus.loading));
    try {
      final habit = await _habitDao.getHabit(event.id);
      if (habit == null) {
        emit(
          state.copyWith(
            status: HabitDetailStatus.failure,
            errorMessage: 'Habit not found',
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: HabitDetailStatus.success,
            habit: habit,
          ),
        );
      }
    } catch (error) {
      emit(
        state.copyWith(
          status: HabitDetailStatus.failure,
          errorMessage: error.toString(),
        ),
      );
    }
  }
}
