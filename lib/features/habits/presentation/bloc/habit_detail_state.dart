part of 'habit_detail_bloc.dart';

enum HabitDetailStatus { initial, loading, success, failure }

class HabitDetailState extends Equatable {
  const HabitDetailState({
    required this.status,
    this.habit,
    this.errorMessage,
  });

  const HabitDetailState.initial()
      : this(status: HabitDetailStatus.initial);

  final HabitDetailStatus status;
  final Habit? habit;
  final String? errorMessage;

  HabitDetailState copyWith({
    HabitDetailStatus? status,
    Habit? habit,
    String? errorMessage,
  }) {
    return HabitDetailState(
      status: status ?? this.status,
      habit: habit ?? this.habit,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, habit, errorMessage];
}
