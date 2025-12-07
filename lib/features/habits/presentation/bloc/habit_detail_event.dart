part of 'habit_detail_bloc.dart';

abstract class HabitDetailEvent extends Equatable {
  const HabitDetailEvent();

  @override
  List<Object?> get props => [];
}

class HabitDetailRequested extends HabitDetailEvent {
  const HabitDetailRequested(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}
