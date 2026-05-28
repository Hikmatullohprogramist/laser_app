import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/database/app_database.dart';
import '../data/sales_repository.dart';

// ─── Events ────────────────────────────────────────────────
abstract class SaleEvent extends Equatable {
  const SaleEvent();
  @override
  List<Object?> get props => [];
}

class SaleSelectClient extends SaleEvent {
  final Client client;
  const SaleSelectClient(this.client);
  @override
  List<Object?> get props => [client];
}

class SaleAddItem extends SaleEvent {
  final Service service;
  final double quantity;
  const SaleAddItem({required this.service, required this.quantity});
  @override
  List<Object?> get props => [service, quantity];
}

class SaleUpdateItem extends SaleEvent {
  final int index;
  final double quantity;
  const SaleUpdateItem({required this.index, required this.quantity});
  @override
  List<Object?> get props => [index, quantity];
}

class SaleRemoveItem extends SaleEvent {
  final int index;
  const SaleRemoveItem(this.index);
  @override
  List<Object?> get props => [index];
}

class SaleUpdatePayment extends SaleEvent {
  final double cash;
  final double card;
  final double debt;
  const SaleUpdatePayment(
      {required this.cash, required this.card, required this.debt});
  @override
  List<Object?> get props => [cash, card, debt];
}

class SaleUpdateDiscount extends SaleEvent {
  final double discount;
  const SaleUpdateDiscount(this.discount);
  @override
  List<Object?> get props => [discount];
}

class SaleComplete extends SaleEvent {
  final int userId;
  final String? note;
  const SaleComplete({required this.userId, this.note});
  @override
  List<Object?> get props => [userId, note];
}

class SaleReset extends SaleEvent {}

class SaleClearClient extends SaleEvent {}

// ─── State ─────────────────────────────────────────────────
class SaleState extends Equatable {
  final Client? selectedClient;
  final List<CartItem> items;
  final double cashAmount;
  final double cardAmount;
  final double debtAmount;
  final double discountAmount;
  final bool isCompleting;
  final bool isCompleted;
  final String? error;

  const SaleState({
    this.selectedClient,
    this.items = const [],
    this.cashAmount = 0,
    this.cardAmount = 0,
    this.debtAmount = 0,
    this.discountAmount = 0,
    this.isCompleting = false,
    this.isCompleted = false,
    this.error,
  });

  double get subtotalAmount =>
      items.fold(0.0, (sum, item) => sum + item.subtotal);

  double get totalAmount => (subtotalAmount - discountAmount).clamp(0.0, double.infinity);

  double get totalPaid => cashAmount + cardAmount + debtAmount;

  double get difference => totalPaid - totalAmount;

  bool get canComplete =>
      selectedClient != null &&
      items.isNotEmpty &&
      (totalPaid - totalAmount).abs() < 0.01;

  SaleState copyWith({
    Client? selectedClient,
    List<CartItem>? items,
    double? cashAmount,
    double? cardAmount,
    double? debtAmount,
    double? discountAmount,
    bool? isCompleting,
    bool? isCompleted,
    String? error,
    bool clearError = false,
    bool clearClient = false,
  }) {
    return SaleState(
      selectedClient:
          clearClient ? null : (selectedClient ?? this.selectedClient),
      items: items ?? this.items,
      cashAmount: cashAmount ?? this.cashAmount,
      cardAmount: cardAmount ?? this.cardAmount,
      debtAmount: debtAmount ?? this.debtAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      isCompleting: isCompleting ?? this.isCompleting,
      isCompleted: isCompleted ?? this.isCompleted,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
        selectedClient,
        items,
        cashAmount,
        cardAmount,
        debtAmount,
        discountAmount,
        isCompleting,
        isCompleted,
        error,
      ];
}

// ─── BLoC ──────────────────────────────────────────────────
class SaleBloc extends Bloc<SaleEvent, SaleState> {
  final SalesRepository _repo;

  SaleBloc(this._repo) : super(const SaleState()) {
    on<SaleSelectClient>(_onSelectClient);
    on<SaleAddItem>(_onAddItem);
    on<SaleUpdateItem>(_onUpdateItem);
    on<SaleRemoveItem>(_onRemoveItem);
    on<SaleUpdatePayment>(_onUpdatePayment);
    on<SaleUpdateDiscount>(_onUpdateDiscount);
    on<SaleComplete>(_onComplete);
    on<SaleReset>(_onReset);
    on<SaleClearClient>(_onClearClient);
  }

  void _onSelectClient(SaleSelectClient event, Emitter<SaleState> emit) {
    emit(state.copyWith(selectedClient: event.client, clearError: true));
  }

  void _onAddItem(SaleAddItem event, Emitter<SaleState> emit) {
    final newItems = List<CartItem>.from(state.items)
      ..add(CartItem(service: event.service, quantity: event.quantity));
    emit(state.copyWith(items: newItems, clearError: true));
    _autoFillPayment(emit, newItems);
  }

  void _onUpdateItem(SaleUpdateItem event, Emitter<SaleState> emit) {
    final newItems = List<CartItem>.from(state.items);
    newItems[event.index] =
        newItems[event.index].copyWith(quantity: event.quantity);
    emit(state.copyWith(items: newItems));
    _autoFillPayment(emit, newItems);
  }

  void _onRemoveItem(SaleRemoveItem event, Emitter<SaleState> emit) {
    final newItems = List<CartItem>.from(state.items)..removeAt(event.index);
    emit(state.copyWith(items: newItems));
    _autoFillPayment(emit, newItems);
  }

  void _onUpdatePayment(SaleUpdatePayment event, Emitter<SaleState> emit) {
    emit(state.copyWith(
      cashAmount: event.cash,
      cardAmount: event.card,
      debtAmount: event.debt,
      clearError: true,
    ));
  }

  void _onUpdateDiscount(SaleUpdateDiscount event, Emitter<SaleState> emit) {
    emit(state.copyWith(discountAmount: event.discount, clearError: true));
    // Re-autofill if only cash
    if (state.cardAmount == 0 && state.debtAmount == 0) {
      final total = (state.subtotalAmount - event.discount).clamp(0.0, double.infinity);
      emit(state.copyWith(discountAmount: event.discount, cashAmount: total));
    }
  }

  /// Yangi element qo'shilganda naqd summani avtomatik yangilaydi
  void _autoFillPayment(Emitter<SaleState> emit, List<CartItem> items) {
    final subtotal = items.fold(0.0, (s, i) => s + i.subtotal);
    final total = (subtotal - state.discountAmount).clamp(0.0, double.infinity);
    // Faqat boshqa to'lov yo'q bo'lsa auto-fill naqd
    if (state.cardAmount == 0 && state.debtAmount == 0) {
      emit(state.copyWith(items: items, cashAmount: total));
    }
  }

  Future<void> _onComplete(
      SaleComplete event, Emitter<SaleState> emit) async {
    if (!state.canComplete) {
      emit(state.copyWith(
          error: 'Iltimos barcha maydonlarni to\'ldiring'));
      return;
    }
    emit(state.copyWith(isCompleting: true, clearError: true));
    try {
      await _repo.createSale(
        clientId: state.selectedClient!.id,
        createdBy: event.userId,
        items: state.items,
        cashAmount: state.cashAmount,
        cardAmount: state.cardAmount,
        debtAmount: state.debtAmount,
        discountAmount: state.discountAmount,
        note: event.note,
      );
      emit(state.copyWith(isCompleting: false, isCompleted: true));
    } catch (e) {
      emit(state.copyWith(
          isCompleting: false, error: 'Xatolik: ${e.toString()}'));
    }
  }

  void _onReset(SaleReset event, Emitter<SaleState> emit) {
    emit(const SaleState());
  }

  void _onClearClient(SaleClearClient event, Emitter<SaleState> emit) {
    emit(state.copyWith(clearClient: true, clearError: true));
  }
}
