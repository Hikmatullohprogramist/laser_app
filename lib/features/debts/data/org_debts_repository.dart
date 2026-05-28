import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';

class OrgDebtWithPayments {
  final OrgDebt debt;
  final List<OrgDebtPayment> payments;
  double get remaining => debt.totalAmount - debt.paidAmount;

  const OrgDebtWithPayments({required this.debt, required this.payments});
}

class OrgDebtsRepository {
  final AppDatabase _db;
  OrgDebtsRepository(this._db);

  Future<List<OrgDebtWithPayments>> getAll() async {
    final debts = await (_db.select(_db.orgDebts)
          ..orderBy([(d) => OrderingTerm.desc(d.createdAt)]))
        .get();

    final result = <OrgDebtWithPayments>[];
    for (final debt in debts) {
      final payments = await (_db.select(_db.orgDebtPayments)
            ..where((p) => p.orgDebtId.equals(debt.id))
            ..orderBy([(p) => OrderingTerm.desc(p.paidAt)]))
          .get();
      result.add(OrgDebtWithPayments(debt: debt, payments: payments));
    }
    return result;
  }

  Future<int> createDebt(OrgDebtsCompanion data) =>
      _db.into(_db.orgDebts).insert(data);

  Future<bool> updateDebt(OrgDebtsCompanion data) =>
      _db.update(_db.orgDebts).replace(data);

  Future<int> deleteDebt(int id) =>
      (_db.delete(_db.orgDebts)..where((d) => d.id.equals(id))).go();

  Future<void> addPayment(OrgDebtPaymentsCompanion data, double amount) async {
    await _db.transaction(() async {
      await _db.into(_db.orgDebtPayments).insert(data);
      await _db.customUpdate(
        'UPDATE org_debts SET paid_amount = paid_amount + ? WHERE id = ?',
        variables: [
          Variable.withReal(amount),
          Variable.withInt(data.orgDebtId.value),
        ],
        updates: {_db.orgDebts},
      );
    });
  }
}
