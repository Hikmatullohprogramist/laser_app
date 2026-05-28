import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';

class ClientsRepository {
  final AppDatabase _db;
  ClientsRepository(this._db);

  Future<List<Client>> getAll({String? search}) {
    final q = _db.select(_db.clients);
    if (search != null && search.isNotEmpty) {
      q.where((c) =>
          c.fullName.like('%$search%') | c.phone.like('%$search%'));
    }
    q.orderBy([(c) => OrderingTerm.asc(c.fullName)]);
    return q.get();
  }

  Future<Client?> getById(int id) =>
      (_db.select(_db.clients)..where((c) => c.id.equals(id)))
          .getSingleOrNull();

  Future<int> create(ClientsCompanion data) =>
      _db.into(_db.clients).insert(data);

  Future<bool> update(ClientsCompanion data) =>
      _db.update(_db.clients).replace(data);

  Future<int> delete(int id) =>
      (_db.delete(_db.clients)..where((c) => c.id.equals(id))).go();

  /// Mijozning qarzini yangilash (qo'shish yoki ayirish)
  Future<void> addDebt(int clientId, double amount) async {
    await _db.customUpdate(
      'UPDATE clients SET total_debt = total_debt + ? WHERE id = ?',
      variables: [Variable.withReal(amount), Variable.withInt(clientId)],
      updates: {_db.clients},
    );
  }

  Future<List<ClientDebtPayment>> getDebtPayments(int clientId) {
    return (_db.select(_db.clientDebtPayments)
          ..where((p) => p.clientId.equals(clientId))
          ..orderBy([(p) => OrderingTerm.desc(p.paidAt)]))
        .get();
  }

  Future<int> addDebtPayment(ClientDebtPaymentsCompanion data) =>
      _db.into(_db.clientDebtPayments).insert(data);
}
