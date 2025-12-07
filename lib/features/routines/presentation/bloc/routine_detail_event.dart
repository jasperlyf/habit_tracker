part of 'routine_detail_bloc.dart';

abstract class RoutineDetailEvent extends Equatable {
  const RoutineDetailEvent();

  @override
  List<Object?> get props => [];
}

class RoutineDetailRequested extends RoutineDetailEvent {
  const RoutineDetailRequested(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}
