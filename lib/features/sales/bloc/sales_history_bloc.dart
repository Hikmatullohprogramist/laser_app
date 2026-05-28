import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/sales_repository.dart';

// ─── Events ────────────────────────────────────────────────
abstract class SalesHistoryEvent extends Equatable {
  const SalesHistoryEvent();
  @override
  List<Object?> get props => [];
}

class SalesHistoryLoad extends SalesHistoryEvent {
  final DateTime from;
  final DateTime to;
  const SalesHistoryLoad({required this.from, required this.to});
  @override
  List<Object?> get props => [from, to];
}

// ─── State ─────────────────────────────────────────────────
class SalesHistoryState extends Equatable {
  final bool isLoading;
  final List<SaleWithDetails> sales;
  final DateTime? from;
  final DateTime? to;
  final String? error;

  const SalesHistoryState({
    this.isLoading = false,
    this.sales = const [],
    this.from,
    this.to,
    this.error,
  });

  double get totalAmount =>
      sales.fold(0.0, (s, sd) => s + sd.sale.totalAmount);
  double get totalCash =>
      sales.fold(0.0, (s, sd) => s + (sd.payment?.cashAmount ?? 0));
  double get totalCard =>
      sales.fold(0.0, (s, sd) => s + (sd.payment?.cardAmount ?? 0));
  double get totalDebt =>
      sales.fold(0.0, (s, sd) => s + (sd.payment?.debtAmount ?? 0));

  SalesHistoryState copyWith({
    bool? isLoading,
    List<SaleWithDetails>? sales,
    DateTime? from,
    DateTime? to,
    String? error,
  }) =>
      SalesHistoryState(
        isLoading: isLoading ?? this.isLoading,
        sales: sales ?? this.sales,
        from: from ?? this.from,
        to: to ?? this.to,
        error: error ?? this.error,
      );

  @override
  List<Object?> get props => [isLoading, sales, from, to, error];
}

// ─── BLoC ──────────────────────────────────────────────────
class SalesHistoryBloc extends Bloc<SalesHistoryEvent, SalesHistoryState> {
  final SalesRepository _repo;

  SalesHistoryBloc(this._repo) : super(const SalesHistoryState()) {
    on<SalesHistoryLoad>(_onLoad);
  }

  Future<void> _onLoad(
      SalesHistoryLoad event, Emitter<SalesHistoryState> emit) async {
    emit(state.copyWith(
        isLoading: true, from: event.from, to: event.to, error: null));
    try {
      final sales = await _repo.getSalesForRange(event.from, event.to);
      emit(state.copyWith(isLoading: false, sales: sales));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }
}
