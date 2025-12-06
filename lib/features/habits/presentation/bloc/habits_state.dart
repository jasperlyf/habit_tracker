import 'package:equatable/equatable.dart';
import '../../domain/entities/habit.dart';

abstract class HabitsState extends Equatable {
  const HabitsState();

  @override
  List<Object?> get props => [];
}

class HabitsLoading extends HabitsState {}

class HabitsLoaded extends HabitsState {
  final List<Habit> habits;
  const HabitsLoaded(this.habits);

  @override
  List<Object?> get props => [habits];
}

class HabitError extends HabitsState {
  final String message;
  const HabitError(this.message);

  @override
  List<Object?> get props => [message];
}
