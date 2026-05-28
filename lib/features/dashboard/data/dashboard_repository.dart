import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';

class DashboardStats {
  final double totalRevenue;
  final double cashRevenue;
  final double cardRevenue;
  final double debtRevenue;
  final double totalClientDebt;
  final double totalOrgDebt;
  final int saleCount;

  /// Kassadagi haqiqiy naqd pul (barcha vaqt uchun balans)
  final double cashInRegister;

  const DashboardStats({
    required this.totalRevenue,
    required this.cashRevenue,
    required this.cardRevenue,
    required this.debtRevenue,
    required this.totalClientDebt,
    required this.totalOrgDebt,
    required this.saleCount,
    required this.cashInRegister,
  });
}

class DailyStat {
  final DateTime date;
  final double revenue;
  const DailyStat({required this.date, required this.revenue});
}

class DashboardRepository {
  final AppDatabase _db;
  DashboardRepository(this._db);

  Future<DashboardStats> getStats(DateTime from, DateTime to) async {
    final toEnd = DateTime(to.year, to.month, to.day, 23, 59, 59);

    // Revenue from payments in date range
    final paymentRows =
        await (_db.select(_db.payments).join([
              innerJoin(_db.sales, _db.sales.id.equalsExp(_db.payments.saleId)),
            ])..where(
              _db.sales.soldAt.isBiggerOrEqualValue(from) &
                  _db.sales.soldAt.isSmallerOrEqualValue(toEnd),
            ))
            .get();

    double cash = 0, card = 0, debt = 0;
    for (final row in paymentRows) {
      final p = row.readTable(_db.payments);
      cash += p.cashAmount;
      card += p.cardAmount;
      debt += p.debtAmount;
    }

    final saleCount =
        await (_db.select(_db.sales)..where(
              (s) =>
                  s.soldAt.isBiggerOrEqualValue(from) &
                  s.soldAt.isSmallerOrEqualValue(toEnd),
            ))
            .get()
            .then((r) => r.length);

    // Total client debt
    final clientDebtResult = await _db
        .customSelect(
          'SELECT COALESCE(SUM(total_debt), 0) AS total FROM clients',
        )
        .getSingle();
    final totalClientDebt = clientDebtResult.read<double>('total');

    // Total org debt remaining
    final orgDebtResult = await _db
        .customSelect(
          'SELECT COALESCE(SUM(total_amount - paid_amount), 0) AS total FROM org_debts',
        )
        .getSingle();
    final totalOrgDebt = orgDebtResult.read<double>('total');

    // Kassadagi naqd pul (barcha vaqt, date filter yo'q):
    //   + savdolardan kelgan naqd (payments.cash_amount)
    //   + mijozlar qarzini naqd qaytargan (client_debt_payments where cash)
    //   - tashkilot qarzini naqd to'lagan (org_debt_payments where cash)
    final registerResult = await _db.customSelect('''
      SELECT
        (SELECT COALESCE(SUM(cash_amount), 0) FROM payments)
        + (SELECT COALESCE(SUM(amount), 0) FROM client_debt_payments WHERE payment_method = 'cash')
        - (SELECT COALESCE(SUM(amount), 0) FROM org_debt_payments WHERE payment_method = 'cash')
        AS balance
    ''').getSingle();
    final cashInRegister = registerResult.read<double>('balance');

    return DashboardStats(
      totalRevenue: cash + card + debt,
      cashRevenue: cash,
      cardRevenue: card,
      debtRevenue: debt,
      totalClientDebt: totalClientDebt,
      totalOrgDebt: totalOrgDebt,
      saleCount: saleCount,
      cashInRegister: cashInRegister,
    );
  }

  Future<List<DailyStat>> getDailyStats(DateTime from, DateTime to) async {
    final toEnd = DateTime(to.year, to.month, to.day, 23, 59, 59);
    // Drift stores DateTimeColumn as Unix SECONDS (not ms).
    // See drift SqlTypes.toSql: millisecondsSinceEpoch ~/ 1000
    final rows = await _db
        .customSelect(
          '''
      SELECT
        DATE(sold_at, 'unixepoch', 'localtime') AS day,
        SUM(total_amount) AS revenue
      FROM sales
      WHERE sold_at >= ? AND sold_at <= ?
      GROUP BY day
      ORDER BY day
      ''',
          variables: [
            Variable.withInt(from.millisecondsSinceEpoch ~/ 1000),
            Variable.withInt(toEnd.millisecondsSinceEpoch ~/ 1000),
          ],
        )
        .get();

    return rows.map((r) {
      final dayStr = r.read<String>('day');
      final parts = dayStr.split('-');
      return DailyStat(
        date: DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        ),
        revenue: r.read<double>('revenue'),
      );
    }).toList();
  }

  Future<List<Client>> getTopDebtors({int limit = 10}) async {
    return (_db.select(_db.clients)
          ..where((c) => c.totalDebt.isBiggerThanValue(0))
          ..orderBy([(c) => OrderingTerm.desc(c.totalDebt)])
          ..limit(limit))
        .get();
  }
}
