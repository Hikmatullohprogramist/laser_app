import 'package:drift/drift.dart' show Value;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/database/app_database.dart';
import '../data/clients_repository.dart';

// ─── Events ────────────────────────────────────────────────
abstract class ClientsEvent extends Equatable {
  const ClientsEvent();
  @override
  List<Object?> get props => [];
}

class ClientsLoad extends ClientsEvent {
  final String? search;
  const ClientsLoad({this.search});
  @override
  List<Object?> get props => [search];
}

class ClientsAdd extends ClientsEvent {
  final String fullName;
  final String? phone;
  const ClientsAdd({required this.fullName, this.phone});
  @override
  List<Object?> get props => [fullName, phone];
}

class ClientsUpdate extends ClientsEvent {
  final Client client;
  final String fullName;
  final String? phone;
  const ClientsUpdate(
      {required this.client, required this.fullName, this.phone});
  @override
  List<Object?> get props => [client, fullName, phone];
}

class ClientsDelete extends ClientsEvent {
  final int id;
  const ClientsDelete(this.id);
  @override
  List<Object?> get props => [id];
}

class ClientPayDebt extends ClientsEvent {
  final int clientId;
  final double amount;
  final String paymentMethod;
  const ClientPayDebt({
    required this.clientId,
    required this.amount,
    required this.paymentMethod,
  });
  @override
  List<Object?> get props => [clientId, amount, paymentMethod];
}

// ─── States ────────────────────────────────────────────────
abstract class ClientsState extends Equatable {
  const ClientsState();
  @override
  List<Object?> get props => [];
}

class ClientsInitial extends ClientsState {}

class ClientsLoading extends ClientsState {}

class ClientsLoaded extends ClientsState {
  final List<Client> clients;
  const ClientsLoaded(this.clients);
  @override
  List<Object?> get props => [clients];
}

class ClientsError extends ClientsState {
  final String message;
  const ClientsError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── BLoC ──────────────────────────────────────────────────
class ClientsBloc extends Bloc<ClientsEvent, ClientsState> {
  final ClientsRepository _repo;
  String? _lastSearch;

  ClientsBloc(this._repo) : super(ClientsInitial()) {
    on<ClientsLoad>(_onLoad);
    on<ClientsAdd>(_onAdd);
    on<ClientsUpdate>(_onUpdate);
    on<ClientsDelete>(_onDelete);
    on<ClientPayDebt>(_onPayDebt);
  }

  Future<void> _onLoad(ClientsLoad event, Emitter<ClientsState> emit) async {
    _lastSearch = event.search;
    emit(ClientsLoading());
    try {
      final clients = await _repo.getAll(search: event.search);
      emit(ClientsLoaded(clients));
    } catch (e) {
      emit(ClientsError(e.toString()));
    }
  }

  Future<void> _onAdd(ClientsAdd event, Emitter<ClientsState> emit) async {
    try {
      await _repo.create(ClientsCompanion.insert(
        fullName: event.fullName,
        phone: Value(event.phone),
      ));
      add(ClientsLoad(search: _lastSearch));
    } catch (e) {
      emit(ClientsError(e.toString()));
    }
  }

  Future<void> _onUpdate(
      ClientsUpdate event, Emitter<ClientsState> emit) async {
    try {
      await _repo.update(ClientsCompanion(
        id: Value(event.client.id),
        fullName: Value(event.fullName),
        phone: Value(event.phone),
      ));
      add(ClientsLoad(search: _lastSearch));
    } catch (e) {
      emit(ClientsError(e.toString()));
    }
  }

  Future<void> _onDelete(
      ClientsDelete event, Emitter<ClientsState> emit) async {
    try {
      await _repo.delete(event.id);
      add(ClientsLoad(search: _lastSearch));
    } catch (e) {
      emit(ClientsError(e.toString()));
    }
  }

  Future<void> _onPayDebt(
      ClientPayDebt event, Emitter<ClientsState> emit) async {
    try {
      await _repo.addDebtPayment(ClientDebtPaymentsCompanion.insert(
        clientId: event.clientId,
        amount: event.amount,
        paymentMethod: event.paymentMethod,
      ));
      await _repo.addDebt(event.clientId, -event.amount);
      add(ClientsLoad(search: _lastSearch));
    } catch (e) {
      emit(ClientsError(e.toString()));
    }
  }
}
