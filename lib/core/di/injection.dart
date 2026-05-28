import 'package:get_it/get_it.dart';
import '../database/app_database.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/services/data/services_repository.dart';
import '../../features/clients/data/clients_repository.dart';
import '../../features/sales/data/sales_repository.dart';
import '../../features/debts/data/org_debts_repository.dart';
import '../../features/dashboard/data/dashboard_repository.dart';
import '../../features/users/data/users_repository.dart';

final getIt = GetIt.instance;

void setupDI() {
  // Database
  getIt.registerSingleton<AppDatabase>(AppDatabase());

  // Repositories
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepository(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<ServicesRepository>(
    () => ServicesRepository(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<ClientsRepository>(
    () => ClientsRepository(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<SalesRepository>(
    () => SalesRepository(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<OrgDebtsRepository>(
    () => OrgDebtsRepository(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<DashboardRepository>(
    () => DashboardRepository(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<UsersRepository>(
    () => UsersRepository(getIt<AppDatabase>()),
  );
}
