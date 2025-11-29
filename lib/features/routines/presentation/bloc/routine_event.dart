import 'package:equatable/equatable.dart';
import '../../data/models/routine_model.dart';

abstract class RoutineEvent extends Equatable {
  const RoutineEvent();

  @override
  List<Object?> get props => [];
}

class LoadRoutines extends RoutineEvent {}

class AddRoutineEvent extends RoutineEvent {
  final RoutineModel routine;
  const AddRoutineEvent(this.routine);

  @override
  List<Object?> get props => [routine];
}

class DeleteRoutineEvent extends RoutineEvent {
  final String id;
  const DeleteRoutineEvent(this.id);

  @override
  List<Object?> get props => [id];
}

class UpdateRoutineEvent extends RoutineEvent {
  final RoutineModel routine;
  const UpdateRoutineEvent(this.routine);

  @override
  List<Object?> get props => [routine];
}
