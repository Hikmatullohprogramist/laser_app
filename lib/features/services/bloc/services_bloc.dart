import 'package:drift/drift.dart' show Value;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/database/app_database.dart';
import '../data/services_repository.dart';

// ─── Events ────────────────────────────────────────────────
abstract class ServicesEvent extends Equatable {
  const ServicesEvent();
  @override
  List<Object?> get props => [];
}

class ServicesLoad extends ServicesEvent {}

class ServicesAdd extends ServicesEvent {
  final String name;
  final String unitType;
  final double pricePerUnit;
  const ServicesAdd(
      {required this.name,
      required this.unitType,
      required this.pricePerUnit});
  @override
  List<Object?> get props => [name, unitType, pricePerUnit];
}

class ServicesUpdate extends ServicesEvent {
  final Service service;
  final String name;
  final String unitType;
  final double pricePerUnit;
  final bool isActive;
  const ServicesUpdate({
    required this.service,
    required this.name,
    required this.unitType,
    required this.pricePerUnit,
    required this.isActive,
  });
  @override
  List<Object?> get props => [service, name, unitType, pricePerUnit, isActive];
}

class ServicesDelete extends ServicesEvent {
  final int id;
  const ServicesDelete(this.id);
  @override
  List<Object?> get props => [id];
}

// ─── States ────────────────────────────────────────────────
abstract class ServicesState extends Equatable {
  const ServicesState();
  @override
  List<Object?> get props => [];
}

class ServicesInitial extends ServicesState {}

class ServicesLoading extends ServicesState {}

class ServicesLoaded extends ServicesState {
  final List<Service> services;
  const ServicesLoaded(this.services);
  @override
  List<Object?> get props => [services];
}

class ServicesError extends ServicesState {
  final String message;
  const ServicesError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── BLoC ──────────────────────────────────────────────────
class ServicesBloc extends Bloc<ServicesEvent, ServicesState> {
  final ServicesRepository _repo;

  ServicesBloc(this._repo) : super(ServicesInitial()) {
    on<ServicesLoad>(_onLoad);
    on<ServicesAdd>(_onAdd);
    on<ServicesUpdate>(_onUpdate);
    on<ServicesDelete>(_onDelete);
  }

  Future<void> _onLoad(ServicesLoad event, Emitter<ServicesState> emit) async {
    emit(ServicesLoading());
    try {
      final services = await _repo.getAll();
      emit(ServicesLoaded(services));
    } catch (e) {
      emit(ServicesError(e.toString()));
    }
  }

  Future<void> _onAdd(ServicesAdd event, Emitter<ServicesState> emit) async {
    try {
      await _repo.create(ServicesCompanion.insert(
        name: event.name,
        unitType: event.unitType,
        pricePerUnit: event.pricePerUnit,
      ));
      add(ServicesLoad());
    } catch (e) {
      emit(ServicesError(e.toString()));
    }
  }

  Future<void> _onUpdate(
      ServicesUpdate event, Emitter<ServicesState> emit) async {
    try {
      await _repo.update(ServicesCompanion(
        id: Value(event.service.id),
        name: Value(event.name),
        unitType: Value(event.unitType),
        pricePerUnit: Value(event.pricePerUnit),
        isActive: Value(event.isActive),
      ));
      add(ServicesLoad());
    } catch (e) {
      emit(ServicesError(e.toString()));
    }
  }

  Future<void> _onDelete(
      ServicesDelete event, Emitter<ServicesState> emit) async {
    try {
      await _repo.delete(event.id);
      add(ServicesLoad());
    } catch (e) {
      emit(ServicesError(e.toString()));
    }
  }
}
