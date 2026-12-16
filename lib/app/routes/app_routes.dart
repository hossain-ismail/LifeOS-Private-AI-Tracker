/// Route names. Every page is reached through a name from here, so a path is
/// never typed twice.
abstract class AppRoutes {
  static const String splash = '/splash';
  static const String lock = '/lock';
  static const String pinSetup = '/lock/setup';
  static const String welcome = '/welcome';
  static const String profileSetup = '/profile-setup';
  static const String shell = '/';
  static const String settings = '/settings';
  static const String accounts = '/accounts';
  static const String accountForm = '/accounts/form';
  static const String categories = '/categories';
  static const String categoryForm = '/categories/form';
  static const String transactionForm = '/transactions/form';
  static const String reports = '/reports';
  static const String budgets = '/budgets';
  static const String budgetForm = '/budgets/form';
  static const String timeForm = '/time/form';
  static const String timeReports = '/time/reports';
  static const String healthForm = '/health/form';
  static const String healthCharts = '/health/charts';
  static const String meals = '/health/meals';
  static const String mealForm = '/health/meals/form';
  static const String medicines = '/health/medicines';
  static const String medicineForm = '/health/medicines/form';
  static const String goals = '/goals';
  static const String goalForm = '/goals/form';
  static const String documents = '/documents';
  static const String documentForm = '/documents/form';
  static const String backup = '/backup';
  static const String aiModels = '/ai/models';
  static const String quickAdd = '/ai/quick-add';
  static const String assistant = '/ai';
}
