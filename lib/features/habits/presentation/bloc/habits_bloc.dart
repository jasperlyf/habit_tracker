import 'package:bloc/bloc.dart';
import 'habits_event.dart';
import 'habits_state.dart';
import '../../domain/repositories/habit_repository.dart';
import 'package:habit_tracker/core/notifications/notification_service.dart';
import '../../domain/entities/habit.dart';

class HabitsBloc extends Bloc<HabitsEvent, HabitsState> {
  final HabitRepository repository;

  HabitsBloc({required this.repository}) : super(HabitsLoading()) {
    on<LoadHabits>(_onLoad);
    on<AddHabit>(_onAdd);
    on<UpdateHabit>(_onUpdate);
    on<DeleteHabit>(_onDelete);
    on<MarkComplete>(_onMarkComplete);
    on<ToggleFocus>(_onToggleFocus);
    on<ToggleHabitNotification>(_onToggleNotification);
  }

  Future<void> _onLoad(LoadHabits event, Emitter<HabitsState> emit) async {
    emit(HabitsLoading());
    try {
      final list = await repository.getHabits();
      for (final habit in list) {
        await _updateReminder(habit);
      }
      emit(HabitsLoaded(list));
    } catch (e) {
      emit(HabitError(e.toString()));
    }
  }

  Future<void> _onAdd(AddHabit event, Emitter<HabitsState> emit) async {
    try {
      await repository.addHabit(event.habit);
      await _updateReminder(event.habit);
      final list = await repository.getHabits();
      emit(HabitsLoaded(list));
    } catch (e) {
      emit(HabitError(e.toString()));
    }
  }

  Future<void> _onUpdate(UpdateHabit event, Emitter<HabitsState> emit) async {
    try {
      await repository.updateHabit(event.habit);
      await _updateReminder(event.habit);
      final list = await repository.getHabits();
      emit(HabitsLoaded(list));
    } catch (e) {
      emit(HabitError(e.toString()));
    }
  }

  Future<void> _onDelete(DeleteHabit event, Emitter<HabitsState> emit) async {
    try {
      await NotificationService.instance.cancelHabitReminder(event.id);
      await repository.deleteHabit(event.id);
      final list = await repository.getHabits();
      emit(HabitsLoaded(list));
    } catch (e) {
      emit(HabitError(e.toString()));
    }
  }

  Future<void> _onMarkComplete(
    MarkComplete event,
    Emitter<HabitsState> emit,
  ) async {
    try {
      await repository.markComplete(event.id);
      final list = await repository.getHabits();
      emit(HabitsLoaded(list));
    } catch (e) {
      emit(HabitError(e.toString()));
    }
  }

  Future<void> _onToggleFocus(
    ToggleFocus event,
    Emitter<HabitsState> emit,
  ) async {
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

  Future<void> _onToggleNotification(
    ToggleHabitNotification event,
    Emitter<HabitsState> emit,
  ) async {
    try {
      final updatedHabit = event.habit.copyWith(
        notificationEnabled: event.enabled,
        updatedAt: DateTime.now(),
      );
      await repository.updateHabit(updatedHabit);
      await _updateReminder(updatedHabit);
      final list = await repository.getHabits();
      emit(HabitsLoaded(list));
    } catch (e) {
      emit(HabitError(e.toString()));
    }
  }

  Future<void> _updateReminder(Habit habit) async {
    if (!habit.notificationEnabled || habit.startTime == null) {
      await NotificationService.instance.cancelHabitReminder(habit.id);
      return;
    }
    await NotificationService.instance.scheduleHabitReminder(
      habitId: habit.id,
      title: habit.name,
      startTime: habit.startTime!,
    );
  }
}
