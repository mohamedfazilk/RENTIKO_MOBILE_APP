// Change to true for production environment
const bool isProduction = true;

const String baseUrl = isProduction
    ? 'https://api.myrentiko.com'
    // 'https://rentiko-prod.up.railway.app'
    : 'https://staging-api.myrentiko.com';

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
