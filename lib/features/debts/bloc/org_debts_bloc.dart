import 'package:drift/drift.dart' show Value;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/database/app_database.dart';
import '../data/org_debts_repository.dart';

// ─── Events ────────────────────────────────────────────────
abstract class OrgDebtsEvent extends Equatable {
  const OrgDebtsEvent();
  @override
  List<Object?> get props => [];
}

class OrgDebtsLoad extends OrgDebtsEvent {}

class OrgDebtAdd extends OrgDebtsEvent {
  final String creditorName;
  final String? description;
  final double totalAmount;
  final double? dollarAmount;
  final DateTime? dueDate;
  const OrgDebtAdd({
    required this.creditorName,
    this.description,
    required this.totalAmount,
    this.dollarAmount,
    this.dueDate,
  });
  @override
  List<Object?> get props =>
      [creditorName, description, totalAmount, dollarAmount, dueDate];
}

class OrgDebtUpdate extends OrgDebtsEvent {
  final OrgDebt debt;
  final String creditorName;
  final String? description;
  final double totalAmount;
  final double? dollarAmount;
  final DateTime? dueDate;
  const OrgDebtUpdate({
    required this.debt,
    required this.creditorName,
    this.description,
    required this.totalAmount,
    this.dollarAmount,
    this.dueDate,
  });
  @override
  List<Object?> get props =>
      [debt, creditorName, description, totalAmount, dollarAmount, dueDate];
}

class OrgDebtDelete extends OrgDebtsEvent {
  final int id;
  const OrgDebtDelete(this.id);
  @override
  List<Object?> get props => [id];
}

class OrgDebtPay extends OrgDebtsEvent {
  final int orgDebtId;
  final double amount;
  final String paymentMethod;
  final String? note;
  const OrgDebtPay({
    required this.orgDebtId,
    required this.amount,
    required this.paymentMethod,
    this.note,
  });
  @override
  List<Object?> get props => [orgDebtId, amount, paymentMethod, note];
}

// ─── States ────────────────────────────────────────────────
abstract class OrgDebtsState extends Equatable {
  const OrgDebtsState();
  @override
  List<Object?> get props => [];
}

class OrgDebtsInitial extends OrgDebtsState {}

class OrgDebtsLoading extends OrgDebtsState {}

class OrgDebtsLoaded extends OrgDebtsState {
  final List<OrgDebtWithPayments> debts;
  const OrgDebtsLoaded(this.debts);
  @override
  List<Object?> get props => [debts];
}

class OrgDebtsError extends OrgDebtsState {
  final String message;
  const OrgDebtsError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── BLoC ──────────────────────────────────────────────────
class OrgDebtsBloc extends Bloc<OrgDebtsEvent, OrgDebtsState> {
  final OrgDebtsRepository _repo;

  OrgDebtsBloc(this._repo) : super(OrgDebtsInitial()) {
    on<OrgDebtsLoad>(_onLoad);
    on<OrgDebtAdd>(_onAdd);
    on<OrgDebtUpdate>(_onUpdate);
    on<OrgDebtDelete>(_onDelete);
    on<OrgDebtPay>(_onPay);
  }

  Future<void> _onLoad(OrgDebtsLoad event, Emitter<OrgDebtsState> emit) async {
    emit(OrgDebtsLoading());
    try {
      emit(OrgDebtsLoaded(await _repo.getAll()));
    } catch (e) {
      emit(OrgDebtsError(e.toString()));
    }
  }

  Future<void> _onAdd(OrgDebtAdd event, Emitter<OrgDebtsState> emit) async {
    try {
      await _repo.createDebt(OrgDebtsCompanion.insert(
        creditorName: event.creditorName,
        description: Value(event.description),
        totalAmount: event.totalAmount,
        dollarAmount: Value(event.dollarAmount),
        dueDate: Value(event.dueDate),
      ));
      add(OrgDebtsLoad());
    } catch (e) {
      emit(OrgDebtsError(e.toString()));
    }
  }

  Future<void> _onUpdate(
      OrgDebtUpdate event, Emitter<OrgDebtsState> emit) async {
    try {
      await _repo.updateDebt(OrgDebtsCompanion(
        id: Value(event.debt.id),
        creditorName: Value(event.creditorName),
        description: Value(event.description),
        totalAmount: Value(event.totalAmount),
        dollarAmount: Value(event.dollarAmount),
        dueDate: Value(event.dueDate),
      ));
      add(OrgDebtsLoad());
    } catch (e) {
      emit(OrgDebtsError(e.toString()));
    }
  }

  Future<void> _onDelete(
      OrgDebtDelete event, Emitter<OrgDebtsState> emit) async {
    try {
      await _repo.deleteDebt(event.id);
      add(OrgDebtsLoad());
    } catch (e) {
      emit(OrgDebtsError(e.toString()));
    }
  }

  Future<void> _onPay(OrgDebtPay event, Emitter<OrgDebtsState> emit) async {
    try {
      await _repo.addPayment(
        OrgDebtPaymentsCompanion.insert(
          orgDebtId: event.orgDebtId,
          amount: event.amount,
          paymentMethod: event.paymentMethod,
          note: Value(event.note),
        ),
        event.amount,
      );
      add(OrgDebtsLoad());
    } catch (e) {
      emit(OrgDebtsError(e.toString()));
    }
  }
}
