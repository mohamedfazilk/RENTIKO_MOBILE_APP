import 'package:get/get.dart';
import '../presentation/screens/home/home_page.dart';
import '../presentation/screens/login/login_page.dart';
import '../presentation/screens/splash/splash_page.dart';
import '../presentation/screens/new_rental/new_rental_page.dart';
import '../presentation/screens/category_products/category_products_page.dart';
import '../presentation/screens/verification/site_verification_page.dart';
import '../presentation/screens/verification/warehouse_verification_page.dart';
import '../presentation/screens/verification/mixed_warehouse_page.dart';
import '../presentation/screens/history/rental_history_page.dart';
import '../presentation/screens/work_entries/work_entries_page.dart';
import '../presentation/screens/expenses/expenses_page.dart';
import '../presentation/screens/salary/salary_page.dart';
import '../presentation/screens/stock/stock_lookup_page.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashPage(),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginPage(),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const HomePage(),
    ),
    GetPage(
      name: AppRoutes.newRental,
      page: () => const NewRentalPage(),
    ),
    GetPage(
      name: AppRoutes.categoryProducts,
      page: () => const CategoryProductsPage(),
    ),
    GetPage(
      name: AppRoutes.siteVerification,
      page: () => const SiteVerificationPage(),
    ),
    GetPage(
      name: AppRoutes.warehouseVerification,
      page: () => const WarehouseVerificationPage(),
    ),
    GetPage(
      name: AppRoutes.mixedWarehouseVerification,
      page: () => const MixedWarehousePage(),
    ),
    GetPage(
      name: AppRoutes.rentalHistory,
      page: () => const RentalHistoryPage(),
    ),
    GetPage(
      name: AppRoutes.workEntries,
      page: () => const WorkEntriesPage(),
    ),
    GetPage(
      name: AppRoutes.expenses,
      page: () => const ExpensesPage(),
    ),
    GetPage(
      name: AppRoutes.salary,
      page: () => const SalaryPage(),
    ),
    GetPage(
      name: AppRoutes.stockLookup,
      page: () => const StockLookupPage(),
    ),
  ];
}

