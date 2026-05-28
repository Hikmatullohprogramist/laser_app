import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';

class AuthRepository {
  final AppDatabase _db;
  AuthRepository(this._db);

  Future<User?> login(String username, String password) async {
    final hash = hashPassword(password);
    final query = _db.select(_db.users)
      ..where((u) =>
          u.username.equals(username) &
          u.passwordHash.equals(hash) &
          u.isActive.equals(true));
    return query.getSingleOrNull();
  }

  Future<bool> hasAnyUser() async {
    final count = await _db.select(_db.users).get();
    return count.isNotEmpty;
  }
}
