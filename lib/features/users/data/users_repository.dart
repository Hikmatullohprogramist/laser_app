import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';

class UsersRepository {
  final AppDatabase _db;
  UsersRepository(this._db);

  Future<List<User>> getAll() =>
      (_db.select(_db.users)
            ..orderBy([(u) => OrderingTerm.asc(u.fullName)]))
          .get();

  Future<int> create(UsersCompanion data) =>
      _db.into(_db.users).insert(data);

  Future<bool> update(UsersCompanion data) =>
      _db.update(_db.users).replace(data);

  Future<void> setActive(int id, bool active) async {
    await (_db.update(_db.users)..where((u) => u.id.equals(id)))
        .write(UsersCompanion(isActive: Value(active)));
  }

  Future<void> changePassword(int id, String newPassword) async {
    await (_db.update(_db.users)..where((u) => u.id.equals(id)))
        .write(UsersCompanion(passwordHash: Value(hashPassword(newPassword))));
  }
}
