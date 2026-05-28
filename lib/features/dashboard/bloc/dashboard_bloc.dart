import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/dashboard_repository.dart';
import '../../../core/database/app_database.dart';

// ─── Events ────────────────────────────────────────────────
abstract class DashboardEvent extends Equatable {
  const DashboardEvent();
  @override
  List<Object?> get props => [];
}

class DashboardLoad extends DashboardEvent {
  final DateTime from;
  final DateTime to;
  const DashboardLoad({required this.from, required this.to});
  @override
  List<Object?> get props => [from, to];
}

// ─── State ─────────────────────────────────────────────────
class DashboardState extends Equatable {
  final bool isLoading;
  final DashboardStats? stats;
  final List<DailyStat> dailyStats;
  final List<Client> topDebtors;
  final DateTime? from;
  final DateTime? to;
  final String? error;

  const DashboardState({
    this.isLoading = false,
    this.stats,
    this.dailyStats = const [],
    this.topDebtors = const [],
    this.from,
    this.to,
    this.error,
  });

  DashboardState copyWith({
    bool? isLoading,
    DashboardStats? stats,
    List<DailyStat>? dailyStats,
    List<Client>? topDebtors,
    DateTime? from,
    DateTime? to,
    String? error,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      stats: stats ?? this.stats,
      dailyStats: dailyStats ?? this.dailyStats,
      topDebtors: topDebtors ?? this.topDebtors,
      from: from ?? this.from,
      to: to ?? this.to,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props =>
      [isLoading, stats, dailyStats, topDebtors, from, to, error];
}

// ─── BLoC ──────────────────────────────────────────────────
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final DashboardRepository _repo;

  DashboardBloc(this._repo) : super(const DashboardState()) {
    on<DashboardLoad>(_onLoad);
  }

  Future<void> _onLoad(
      DashboardLoad event, Emitter<DashboardState> emit) async {
    emit(state.copyWith(isLoading: true, from: event.from, to: event.to));
    try {
      final stats = await _repo.getStats(event.from, event.to);
      final dailyStats = await _repo.getDailyStats(event.from, event.to);
      final topDebtors = await _repo.getTopDebtors();
      emit(state.copyWith(
        isLoading: false,
        stats: stats,
        dailyStats: dailyStats,
        topDebtors: topDebtors,
        from: event.from,
        to: event.to,
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }
}
