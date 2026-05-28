import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';

class ServicesRepository {
  final AppDatabase _db;
  ServicesRepository(this._db);

  Future<List<Service>> getAll({bool activeOnly = false}) {
    final q = _db.select(_db.services);
    if (activeOnly) q.where((s) => s.isActive.equals(true));
    q.orderBy([(s) => OrderingTerm.asc(s.name)]);
    return q.get();
  }

  Future<int> create(ServicesCompanion data) =>
      _db.into(_db.services).insert(data);

  Future<bool> update(ServicesCompanion data) =>
      _db.update(_db.services).replace(data);

  Future<int> delete(int id) =>
      (_db.delete(_db.services)..where((s) => s.id.equals(id))).go();
}
