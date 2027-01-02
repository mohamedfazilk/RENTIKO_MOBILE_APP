import '../../../../core/config/app_config.dart';

// Base URL dynamically loaded from the active flavor AppConfig
String get baseUrl => AppConfig.instance.baseUrl;
bool get isProduction => AppConfig.instance.isProduction;

// ── Auth ────────────────────────────admi──────────────────────────────────────────
const String loginUrl = 'api/auth/login';

// ── Tenant ────────────────────────────────────────────────────────────────────
const String getUsersUrl = 'api/tenant/users';
const String categoriesUrl = 'api/tenant/categories';
const String productsUrl = 'api/tenant/products';
const String scanResolveUrl = 'api/tenant/scan/resolve';

// ── Parties / Customers ──────────────────────────────────────────────────────
const String partiesUrl = 'api/tenant/parties';

// ── Sites ─────────────────────────────────────────────────────────────────────
const String sitesUrl = 'api/tenant/sites';
const String quickSiteUrl = 'api/tenant/sites/quick';
String siteBasicInfoUrl(String siteId) => 'api/tenant/sites/$siteId/basic-info';
String siteLoadOutUrl(String siteId) =>
    'api/tenant/sites/$siteId/rental/load-out';
// ── Rentals ───────────────────────────────────────────────────────────────────
const String rentalsUrl = 'api/tenant/rentals';
const String mixedWarehouseVerificationUrl =
    'api/tenant/rentals/warehouse-verification';
const String warehouseCandidatesUrl = 'api/tenant/rentals/warehouse-candidates';
const String rentalIssuesUrl = 'api/tenant/rentals/issues';
String siteRentalWorkspaceUrl(String siteId) =>
    'api/tenant/sites/$siteId/rental';
String siteRemoveItemsUrl(String siteId) =>
    'api/tenant/sites/$siteId/rental/remove-items';
String siteReturnVerificationUrl(String siteId) =>
    'api/tenant/sites/$siteId/rental/return-verification';
String siteWarehouseVerificationUrl(String siteId) =>
    'api/tenant/sites/$siteId/rental/warehouse-verification';
String damageRecordPhotosUrl(String siteId, String damageRecordId) =>
    'api/tenant/sites/$siteId/damage-records/$damageRecordId/photos';
String removeDamagePhotoUrl(
  String siteId,
  String damageRecordId,
  String photoId,
) => 'api/tenant/sites/$siteId/damage-records/$damageRecordId/photos/$photoId';
String siteRentalHistoryUrl(String siteId) =>
    'api/tenant/sites/$siteId/rental/history';
// ── Work Entries ─────────────────────────────────────────────────────────────
String siteWorkEntriesUrl(String siteId) =>
    'api/tenant/sites/$siteId/my-work-entries';
String siteWorkEntryRevisionsUrl(String siteId, String workEntryId) =>
    'api/tenant/sites/$siteId/my-work-entries/$workEntryId/revisions';
String siteWorkEntryRemovalUrl(String siteId, String workEntryId) =>
    'api/tenant/sites/$siteId/my-work-entries/$workEntryId/removal';
String siteWorkEntryHistoryUrl(String siteId, String workEntryId) =>
    'api/tenant/sites/$siteId/my-work-entries/$workEntryId/history';
String siteWorkEntryDetailUrl(String siteId, String workEntryId) =>
    'api/tenant/sites/$siteId/my-work-entries/$workEntryId';

// ── Expenses ──────────────────────────────────────────────────────────────────
const String expensesUrl = 'api/tenant/expenses';
const String expenseCategoriesUrl = 'api/tenant/settings/expense-categories';
const String expenseSubjectsUrl = 'api/tenant/settings/expense-subjects';
String expenseBillUrl(String expenseId) =>
    'api/tenant/expenses/$expenseId/bill';

// ── Staff Cash ────────────────────────────────────────────────────────────────
const String myStaffCashUrl = 'api/tenant/me/staff-cash';
const String myStaffCashLedgerUrl = 'api/tenant/me/staff-cash/ledger';
const String myCashSpendsUrl = 'api/tenant/me/cash/spends';

// ── Salary ────────────────────────────────────────────────────────────────────
const String mySalaryTotalsUrl = 'api/tenant/me/salary';
const String mySalaryLedgerUrl = 'api/tenant/me/salary/ledger';
const String mySalaryRequestsUrl = 'api/tenant/me/salary-requests';
String mySalaryRequestDetailUrl(String requestId) =>
    'api/tenant/me/salary-requests/$requestId';

