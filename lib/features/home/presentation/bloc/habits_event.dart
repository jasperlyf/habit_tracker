import 'package:equatable/equatable.dart';
import '../../domain/entities/habit.dart';

abstract class HabitsEvent extends Equatable {
  const HabitsEvent();

  @override
  List<Object?> get props => [];
}

class LoadHabits extends HabitsEvent {}

class AddHabit extends HabitsEvent {
  final Habit habit;
  const AddHabit(this.habit);

  @override
  List<Object?> get props => [habit];
}

class UpdateHabit extends HabitsEvent {
  final Habit habit;
  const UpdateHabit(this.habit);

  @override
  List<Object?> get props => [habit];
}

class DeleteHabit extends HabitsEvent {
  final String id;
  const DeleteHabit(this.id);

  @override
  List<Object?> get props => [id];
}

class MarkComplete extends HabitsEvent {
  final String id;
  const MarkComplete(this.id);

  @override
  List<Object?> get props => [id];
}

class ToggleFocus extends HabitsEvent {
  final String id;
  const ToggleFocus(this.id);

  @override
  List<Object?> get props => [id];
}

class ToggleHabitNotification extends HabitsEvent {
  final Habit habit;
  final bool enabled;
  const ToggleHabitNotification(this.habit, this.enabled);

  @override
  List<Object?> get props => [habit, enabled];
}
