import 'dart:io';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'app_database.g.dart';

// ─── Tables ────────────────────────────────────────────────────────────────

class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fullName => text()();
  TextColumn get username => text().unique()();
  TextColumn get passwordHash => text()();
  // 'admin' | 'cashier'
  TextColumn get role => text().withDefault(const Constant('cashier'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class Services extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  // 'minute' | 'sheet'
  TextColumn get unitType => text()();
  RealColumn get pricePerUnit => real()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class Clients extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fullName => text()();
  TextColumn get phone => text().nullable()();
  RealColumn get totalDebt => real().withDefault(const Constant(0.0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Sales extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get clientId => integer().references(Clients, #id)();
  IntColumn get createdBy => integer().references(Users, #id)();
  RealColumn get totalAmount => real()();
  RealColumn get discountAmount => real().withDefault(const Constant(0.0))();
  DateTimeColumn get soldAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get note => text().nullable()();
}

class SaleItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().references(Sales, #id)();
  IntColumn get serviceId => integer().references(Services, #id)();
  RealColumn get quantity => real()();
  RealColumn get unitPrice => real()();
  RealColumn get subtotal => real()();
}

class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().references(Sales, #id)();
  RealColumn get cashAmount => real().withDefault(const Constant(0.0))();
  RealColumn get cardAmount => real().withDefault(const Constant(0.0))();
  RealColumn get debtAmount => real().withDefault(const Constant(0.0))();
  DateTimeColumn get paidAt => dateTime().withDefault(currentDateAndTime)();
}

class OrgDebts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get creditorName => text()();
  TextColumn get description => text().nullable()();
  RealColumn get totalAmount => real()();
  RealColumn get paidAmount => real().withDefault(const Constant(0.0))();
  RealColumn get dollarAmount => real().nullable()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class OrgDebtPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orgDebtId => integer().references(OrgDebts, #id)();
  RealColumn get amount => real()();
  // 'cash' | 'card'
  TextColumn get paymentMethod => text()();
  DateTimeColumn get paidAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get note => text().nullable()();
}

class ClientDebtPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get clientId => integer().references(Clients, #id)();
  IntColumn get saleId => integer().nullable().references(Sales, #id)();
  RealColumn get amount => real()();
  // 'cash' | 'card'
  TextColumn get paymentMethod => text()();
  DateTimeColumn get paidAt => dateTime().withDefault(currentDateAndTime)();
}

// ─── Database ──────────────────────────────────────────────────────────────

@DriftDatabase(tables: [
  Users,
  Services,
  Clients,
  Sales,
  SaleItems,
  Payments,
  OrgDebts,
  OrgDebtPayments,
  ClientDebtPayments,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          // Default admin user: login = admin / admin123
          await into(users).insert(UsersCompanion.insert(
            fullName: 'Admin',
            username: 'admin',
            passwordHash: hashPassword('admin123'),
            role: const Value('admin'),
          ));
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(sales, sales.discountAmount);
            await m.addColumn(orgDebts, orgDebts.dollarAmount);
          }
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(dbFolder.path, 'laser_app'));
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, 'laser_app.db'));
    return NativeDatabase.createInBackground(file);
  });
}

String hashPassword(String password) {
  final bytes = utf8.encode('laser_salt_2024_$password');
  return sha256.convert(bytes).toString();
}
