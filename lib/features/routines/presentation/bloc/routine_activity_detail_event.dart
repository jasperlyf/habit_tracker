part of 'routine_activity_detail_bloc.dart';

abstract class RoutineActivityDetailEvent extends Equatable {
  const RoutineActivityDetailEvent();

  @override
  List<Object?> get props => [];
}

class RoutineActivityDetailRequested extends RoutineActivityDetailEvent {
  const RoutineActivityDetailRequested({
    required this.routineId,
    required this.itemId,
  });

  final int routineId;
  final int itemId;

  @override
  List<Object?> get props => [routineId, itemId];
}
