part of 'routine_activity_detail_bloc.dart';

enum RoutineActivityDetailStatus { initial, loading, success, failure }

class RoutineActivityDetailState extends Equatable {
  const RoutineActivityDetailState({
    required this.status,
    this.detail,
    this.errorMessage,
  });

  const RoutineActivityDetailState.initial()
      : this(status: RoutineActivityDetailStatus.initial);

  final RoutineActivityDetailStatus status;
  final RoutineItemDetail? detail;
  final String? errorMessage;

  RoutineActivityDetailState copyWith({
    RoutineActivityDetailStatus? status,
    RoutineItemDetail? detail,
    String? errorMessage,
  }) {
    return RoutineActivityDetailState(
      status: status ?? this.status,
      detail: detail ?? this.detail,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, detail, errorMessage];
}
