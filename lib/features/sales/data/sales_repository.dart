import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';

class CartItem {
  final Service service;
  final double quantity;
  double get subtotal => quantity * service.pricePerUnit;

  const CartItem({required this.service, required this.quantity});

  CartItem copyWith({Service? service, double? quantity}) => CartItem(
        service: service ?? this.service,
        quantity: quantity ?? this.quantity,
      );
}

class SaleWithDetails {
  final Sale sale;
  final Client client;
  final List<SaleItem> items;
  final Payment? payment;

  const SaleWithDetails({
    required this.sale,
    required this.client,
    required this.items,
    this.payment,
  });
}

class SalesRepository {
  final AppDatabase _db;
  SalesRepository(this._db);

  /// Savdo yaratish — tranzaksiya ichida barcha jadvallar yangilanadi
  Future<int> createSale({
    required int clientId,
    required int createdBy,
    required List<CartItem> items,
    required double cashAmount,
    required double cardAmount,
    required double debtAmount,
    double discountAmount = 0,
    String? note,
  }) async {
    return _db.transaction(() async {
      final subtotal = items.fold(0.0, (sum, i) => sum + i.subtotal);
      final total = (subtotal - discountAmount).clamp(0.0, double.infinity);

      // 1. Sale
      final saleId = await _db.into(_db.sales).insert(SalesCompanion.insert(
            clientId: clientId,
            createdBy: createdBy,
            totalAmount: total,
            discountAmount: Value(discountAmount),
            soldAt: Value(DateTime.now()),
            note: Value(note),
          ));

      // 2. Sale items
      for (final item in items) {
        await _db.into(_db.saleItems).insert(SaleItemsCompanion.insert(
              saleId: saleId,
              serviceId: item.service.id,
              quantity: item.quantity,
              unitPrice: item.service.pricePerUnit,
              subtotal: item.subtotal,
            ));
      }

      // 3. Payment
      await _db.into(_db.payments).insert(PaymentsCompanion.insert(
            saleId: saleId,
            cashAmount: Value(cashAmount),
            cardAmount: Value(cardAmount),
            debtAmount: Value(debtAmount),
          ));

      // 4. Update client debt if nasiya bor
      if (debtAmount > 0) {
        await _db.customUpdate(
          'UPDATE clients SET total_debt = total_debt + ? WHERE id = ?',
          variables: [
            Variable.withReal(debtAmount),
            Variable.withInt(clientId),
          ],
          updates: {_db.clients},
        );
      }

      return saleId;
    });
  }

  Future<List<SaleWithDetails>> getSalesForRange(
      DateTime from, DateTime to) async {
    final toEnd = DateTime(to.year, to.month, to.day, 23, 59, 59);

    final salesRows = await (_db.select(_db.sales)
          ..where((s) =>
              s.soldAt.isBiggerOrEqualValue(from) &
              s.soldAt.isSmallerOrEqualValue(toEnd))
          ..orderBy([(s) => OrderingTerm.desc(s.soldAt)]))
        .get();

    return _hydrateSales(salesRows);
  }

  Future<List<SaleWithDetails>> getSalesForDate(DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final end = DateTime(date.year, date.month, date.day, 23, 59, 59);
    return getSalesForRange(start, end);
  }

  Future<List<SaleWithDetails>> getClientSales(int clientId) async {
    final salesRows = await (_db.select(_db.sales)
          ..where((s) => s.clientId.equals(clientId))
          ..orderBy([(s) => OrderingTerm.desc(s.soldAt)]))
        .get();
    return _hydrateSales(salesRows);
  }

  Future<List<SaleWithDetails>> _hydrateSales(List<Sale> salesRows) async {
    if (salesRows.isEmpty) return [];

    final saleIds = salesRows.map((s) => s.id).toList();
    final clientIds = salesRows.map((s) => s.clientId).toSet().toList();

    final clients = await (_db.select(_db.clients)
          ..where((c) => c.id.isIn(clientIds)))
        .get();
    final clientMap = {for (final c in clients) c.id: c};

    final allItems = await (_db.select(_db.saleItems)
          ..where((i) => i.saleId.isIn(saleIds)))
        .get();
    final itemsMap = <int, List<SaleItem>>{};
    for (final item in allItems) {
      itemsMap.putIfAbsent(item.saleId, () => []).add(item);
    }

    final allPayments = await (_db.select(_db.payments)
          ..where((p) => p.saleId.isIn(saleIds)))
        .get();
    final paymentMap = {for (final p in allPayments) p.saleId: p};

    final result = <SaleWithDetails>[];
    for (final sale in salesRows) {
      final client = clientMap[sale.clientId];
      if (client == null) continue;
      result.add(SaleWithDetails(
        sale: sale,
        client: client,
        items: itemsMap[sale.id] ?? [],
        payment: paymentMap[sale.id],
      ));
    }
    return result;
  }
}
