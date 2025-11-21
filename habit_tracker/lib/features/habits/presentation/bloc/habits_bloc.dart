import 'package:bloc/bloc.dart';
import 'habits_event.dart';
import 'habits_state.dart';
import '../../domain/repositories/habit_repository.dart';

class HabitsBloc extends Bloc<HabitsEvent, HabitsState> {
  final HabitRepository repository;

  HabitsBloc({required this.repository}) : super(HabitsLoading()) {
    on<LoadHabits>(_onLoad);
    on<AddHabit>(_onAdd);
    on<UpdateHabit>(_onUpdate);
    on<DeleteHabit>(_onDelete);
    on<MarkComplete>(_onMarkComplete);
    on<ToggleFocus>(_onToggleFocus);
  }

  Future<void> _onLoad(LoadHabits event, Emitter<HabitsState> emit) async {
    emit(HabitsLoading());
    try {
      final list = await repository.getHabits();
      emit(HabitsLoaded(list));
    } catch (e) {
      emit(HabitError(e.toString()));
    }
  }

  Future<void> _onAdd(AddHabit event, Emitter<HabitsState> emit) async {
    if (state is HabitsLoaded) {
      try {
        await repository.addHabit(event.habit);
        final list = await repository.getHabits();
        emit(HabitsLoaded(list));
      } catch (e) {
        emit(HabitError(e.toString()));
      }
    }
  }

  Future<void> _onUpdate(UpdateHabit event, Emitter<HabitsState> emit) async {
    if (state is HabitsLoaded) {
      try {
        await repository.updateHabit(event.habit);
        final list = await repository.getHabits();
        emit(HabitsLoaded(list));
      } catch (e) {
        emit(HabitError(e.toString()));
      }
    }
  }

  Future<void> _onDelete(DeleteHabit event, Emitter<HabitsState> emit) async {
    if (state is HabitsLoaded) {
      try {
        await repository.deleteHabit(event.id);
        final list = await repository.getHabits();
        emit(HabitsLoaded(list));
      } catch (e) {
        emit(HabitError(e.toString()));
      }
    }
  }

  Future<void> _onMarkComplete(
    MarkComplete event,
    Emitter<HabitsState> emit,
  ) async {
    if (state is HabitsLoaded) {
      try {
        await repository.markComplete(event.id);
        final list = await repository.getHabits();
        emit(HabitsLoaded(list));
      } catch (e) {
        emit(HabitError(e.toString()));
      }
    }
  }

  Future<void> _onToggleFocus(
    ToggleFocus event,
    Emitter<HabitsState> emit,
  ) async {
    if (state is HabitsLoaded) {
      try {
        final list = await repository.getHabits();
        final index = list.indexWhere((h) => h.id == event.id);
        if (index != -1) {
          final h = list[index];
          await repository.updateHabit(
            h.copyWith(isFocused: !h.isFocused, updatedAt: DateTime.now()),
          );
          final updated = await repository.getHabits();
          emit(HabitsLoaded(updated));
        }
      } catch (e) {
        emit(HabitError(e.toString()));
      }
    }
  }
}
