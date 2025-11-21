import 'package:equatable/equatable.dart';
import '../../data/models/routine_model.dart';

abstract class RoutineState extends Equatable {
  const RoutineState();

  @override
  List<Object?> get props => [];
}

class RoutineLoading extends RoutineState {}

class RoutineLoaded extends RoutineState {
  final List<RoutineModel> routines;
  const RoutineLoaded(this.routines);

  @override
  List<Object?> get props => [routines];
}

class RoutineError extends RoutineState {
  final String message;
  const RoutineError(this.message);

  @override
  List<Object?> get props => [message];
}
