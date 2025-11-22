import 'package:bloc/bloc.dart';
import 'routine_event.dart';
import 'routine_state.dart';
import '../../data/repositories/routine_repository_impl.dart';

class RoutineBloc extends Bloc<RoutineEvent, RoutineState> {
  final RoutineRepositoryImpl repository;

  RoutineBloc({required this.repository}) : super(RoutineLoading()) {
    on<LoadRoutines>(_onLoad);
    on<AddRoutineEvent>(_onAdd);
    on<DeleteRoutineEvent>(_onDelete);
    on<UpdateRoutineEvent>(_onUpdate);
  }

  Future<void> _onLoad(LoadRoutines event, Emitter<RoutineState> emit) async {
    emit(RoutineLoading());
    try {
      final list = await repository.getRoutines();
      emit(RoutineLoaded(list));
    } catch (e) {
      // If the local file is missing/corrupt, fall back to empty so the
      // user can recreate routines without blocking.
      emit(const RoutineLoaded([]));
    }
  }

  Future<void> _onAdd(AddRoutineEvent event, Emitter<RoutineState> emit) async {
    emit(RoutineLoading());
    try {
      await repository.addRoutine(event.routine);
      final list = await repository.getRoutines();
      emit(RoutineLoaded(list));
    } catch (e) {
      emit(RoutineError(e.toString()));
    }
  }

  Future<void> _onDelete(
    DeleteRoutineEvent event,
    Emitter<RoutineState> emit,
  ) async {
    emit(RoutineLoading());
    try {
      await repository.deleteRoutine(event.id);
      final list = await repository.getRoutines();
      emit(RoutineLoaded(list));
    } catch (e) {
      emit(RoutineError(e.toString()));
    }
  }

  Future<void> _onUpdate(
    UpdateRoutineEvent event,
    Emitter<RoutineState> emit,
  ) async {
    emit(RoutineLoading());
    try {
      await repository.updateRoutine(event.routine);
      final list = await repository.getRoutines();
      emit(RoutineLoaded(list));
    } catch (e) {
      emit(RoutineError(e.toString()));
    }
  }
}
