import 'package:drift/drift.dart' show Value;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/database/app_database.dart';
import '../data/users_repository.dart';

// ─── Events ────────────────────────────────────────────────
abstract class UsersEvent extends Equatable {
  const UsersEvent();
  @override
  List<Object?> get props => [];
}

class UsersLoad extends UsersEvent {}

class UsersAdd extends UsersEvent {
  final String fullName;
  final String username;
  final String password;
  final String role;
  const UsersAdd({
    required this.fullName,
    required this.username,
    required this.password,
    required this.role,
  });
  @override
  List<Object?> get props => [fullName, username, role];
}

class UsersUpdate extends UsersEvent {
  final User user;
  final String fullName;
  final String role;
  final bool isActive;
  const UsersUpdate({
    required this.user,
    required this.fullName,
    required this.role,
    required this.isActive,
  });
  @override
  List<Object?> get props => [user, fullName, role, isActive];
}

class UsersChangePassword extends UsersEvent {
  final int userId;
  final String newPassword;
  const UsersChangePassword(
      {required this.userId, required this.newPassword});
  @override
  List<Object?> get props => [userId];
}

class UsersSetActive extends UsersEvent {
  final int userId;
  final bool isActive;
  const UsersSetActive({required this.userId, required this.isActive});
  @override
  List<Object?> get props => [userId, isActive];
}

// ─── States ────────────────────────────────────────────────
abstract class UsersState extends Equatable {
  const UsersState();
  @override
  List<Object?> get props => [];
}

class UsersInitial extends UsersState {}

class UsersLoading extends UsersState {}

class UsersLoaded extends UsersState {
  final List<User> users;
  const UsersLoaded(this.users);
  @override
  List<Object?> get props => [users];
}

class UsersError extends UsersState {
  final String message;
  const UsersError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── BLoC ──────────────────────────────────────────────────
class UsersBloc extends Bloc<UsersEvent, UsersState> {
  final UsersRepository _repo;

  UsersBloc(this._repo) : super(UsersInitial()) {
    on<UsersLoad>(_onLoad);
    on<UsersAdd>(_onAdd);
    on<UsersUpdate>(_onUpdate);
    on<UsersChangePassword>(_onChangePassword);
    on<UsersSetActive>(_onSetActive);
  }

  Future<void> _onLoad(UsersLoad event, Emitter<UsersState> emit) async {
    emit(UsersLoading());
    try {
      emit(UsersLoaded(await _repo.getAll()));
    } catch (e) {
      emit(UsersError(e.toString()));
    }
  }

  Future<void> _onAdd(UsersAdd event, Emitter<UsersState> emit) async {
    try {
      await _repo.create(UsersCompanion.insert(
        fullName: event.fullName,
        username: event.username,
        passwordHash: hashPassword(event.password),
        role: Value(event.role),
      ));
      add(UsersLoad());
    } catch (e) {
      emit(UsersError('Foydalanuvchi qo\'shilmadi: ${e.toString()}'));
    }
  }

  Future<void> _onUpdate(UsersUpdate event, Emitter<UsersState> emit) async {
    try {
      await _repo.update(UsersCompanion(
        id: Value(event.user.id),
        fullName: Value(event.fullName),
        role: Value(event.role),
        isActive: Value(event.isActive),
      ));
      add(UsersLoad());
    } catch (e) {
      emit(UsersError(e.toString()));
    }
  }

  Future<void> _onChangePassword(
      UsersChangePassword event, Emitter<UsersState> emit) async {
    try {
      await _repo.changePassword(event.userId, event.newPassword);
      add(UsersLoad());
    } catch (e) {
      emit(UsersError(e.toString()));
    }
  }

  Future<void> _onSetActive(
      UsersSetActive event, Emitter<UsersState> emit) async {
    try {
      await _repo.setActive(event.userId, event.isActive);
      add(UsersLoad());
    } catch (e) {
      emit(UsersError(e.toString()));
    }
  }
}
