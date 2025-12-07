part of 'routine_detail_bloc.dart';

enum RoutineDetailStatus { initial, loading, success, failure }

class RoutineDetailState extends Equatable {
  const RoutineDetailState({
    required this.status,
    this.routine,
    this.errorMessage,
  });

  const RoutineDetailState.initial()
      : this(status: RoutineDetailStatus.initial);

  final RoutineDetailStatus status;
  final RoutineWithItems? routine;
  final String? errorMessage;

  RoutineDetailState copyWith({
    RoutineDetailStatus? status,
    RoutineWithItems? routine,
    String? errorMessage,
  }) {
    return RoutineDetailState(
      status: status ?? this.status,
      routine: routine ?? this.routine,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, routine, errorMessage];
}
