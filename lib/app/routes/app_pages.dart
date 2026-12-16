import 'package:get/get.dart';

import '../../features/app_lock/presentation/lock_page.dart';
import '../../features/app_lock/presentation/pin_setup_page.dart';
import '../../features/finance/presentation/account_form_page.dart';
import '../../features/finance/presentation/accounts_page.dart';
import '../../features/finance/presentation/budget_form_page.dart';
import '../../features/finance/presentation/budgets_page.dart';
import '../../features/finance/presentation/categories_page.dart';
import '../../features/finance/presentation/category_form_page.dart';
import '../../features/finance/presentation/reports_page.dart';
import '../../features/finance/presentation/transaction_form_page.dart';
import '../../features/documents/presentation/document_form_page.dart';
import '../../features/documents/presentation/documents_page.dart';
import '../../features/backup/presentation/backup_binding.dart';
import '../../features/backup/presentation/backup_page.dart';
import '../../features/goals/presentation/goal_form_page.dart';
import '../../features/goals/presentation/goals_page.dart';
import '../../features/health/presentation/health_charts_page.dart';
import '../../features/health/presentation/health_form_page.dart';
import '../../features/health/presentation/meal_form_page.dart';
import '../../features/health/presentation/meals_page.dart';
import '../../features/health/presentation/medicine_form_page.dart';
import '../../features/health/presentation/medicines_page.dart';
import '../../features/onboarding/presentation/welcome_page.dart';
import '../../features/time/presentation/time_form_page.dart';
import '../../features/time/presentation/time_reports_page.dart';
import '../../features/profile/presentation/profile_setup_page.dart';
import '../bindings/finance_bindings.dart';
import '../../features/ai/models/presentation/models_page.dart';
import '../../features/ai/chat/presentation/assistant_page.dart';
import '../../features/ai/quickadd/presentation/quick_add_page.dart';
import '../bindings/ai_models_binding.dart';
import '../bindings/assistant_binding.dart';
import '../bindings/quick_add_binding.dart';
import '../bindings/documents_bindings.dart';
import '../bindings/goals_bindings.dart';
import '../bindings/health_bindings.dart';
import '../bindings/meal_bindings.dart';
import '../bindings/medicine_bindings.dart';
import '../bindings/profile_setup_binding.dart';
import '../bindings/shell_binding.dart';
import '../bindings/splash_binding.dart';
import '../bindings/time_bindings.dart';
import '../settings/settings_page.dart';
import '../shell/shell_page.dart';
import '../splash/splash_page.dart';
import 'app_routes.dart';

abstract class AppPages {
  static final List<GetPage<dynamic>> pages = [
    GetPage<void>(
      name: AppRoutes.splash,
      page: () => const SplashPage(),
      binding: SplashBinding(),
    ),
    GetPage<void>(name: AppRoutes.lock, page: () => const LockPage()),
    GetPage<void>(name: AppRoutes.pinSetup, page: () => const PinSetupPage()),
    GetPage<void>(name: AppRoutes.welcome, page: () => const WelcomePage()),
    GetPage<void>(
      name: AppRoutes.profileSetup,
      page: () => const ProfileSetupPage(),
      binding: ProfileSetupBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.shell,
      page: () => const ShellPage(),
      binding: ShellBinding(),
    ),
    GetPage<void>(name: AppRoutes.settings, page: () => const SettingsPage()),
    GetPage<void>(
      name: AppRoutes.accounts,
      page: () => const AccountsPage(),
      binding: AccountsBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.accountForm,
      page: () => const AccountFormPage(),
      binding: AccountFormBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.categories,
      page: () => const CategoriesPage(),
      binding: CategoriesBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.transactionForm,
      page: () => const TransactionFormPage(),
      binding: TransactionFormBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.reports,
      page: () => const ReportsPage(),
      binding: ReportsBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.budgets,
      page: () => const BudgetsPage(),
      binding: BudgetsBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.budgetForm,
      page: () => const BudgetFormPage(),
      binding: BudgetFormBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.timeForm,
      page: () => const TimeFormPage(),
      binding: TimeFormBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.timeReports,
      page: () => const TimeReportsPage(),
      binding: TimeReportsBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.healthForm,
      page: () => const HealthFormPage(),
      binding: HealthFormBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.healthCharts,
      page: () => const HealthChartsPage(),
      binding: HealthChartsBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.meals,
      page: () => const MealsPage(),
      binding: MealsBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.mealForm,
      page: () => const MealFormPage(),
      binding: MealFormBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.medicines,
      page: () => const MedicinesPage(),
      binding: MedicinesBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.medicineForm,
      page: () => const MedicineFormPage(),
      binding: MedicineFormBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.goals,
      page: () => const GoalsPage(),
      binding: GoalsBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.goalForm,
      page: () => const GoalFormPage(),
      binding: GoalFormBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.backup,
      page: () => const BackupPage(),
      binding: BackupBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.documents,
      page: () => const DocumentsPage(),
      binding: DocumentsBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.documentForm,
      page: () => const DocumentFormPage(),
      binding: DocumentFormBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.assistant,
      page: () => const AssistantPage(),
      binding: AssistantBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.quickAdd,
      page: () => const QuickAddPage(),
      binding: QuickAddBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.aiModels,
      page: () => const ModelsPage(),
      binding: AiModelsBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.categoryForm,
      page: () => const CategoryFormPage(),
      binding: CategoryFormBinding(),
    ),
  ];
}
