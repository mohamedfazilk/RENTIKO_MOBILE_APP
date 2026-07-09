// Change to true for production environment
const bool isProduction = true;

const String baseUrl = isProduction
    ? 'https://api.myrentiko.com'
    // 'https://rentiko-prod.up.railway.app'
    : 'https://rentiko-staging.up.railway.app';

// ── Auth ──────────────────────────────────────────────────────────────────────
const String loginUrl = 'api/auth/login';

// ── Tenant ────────────────────────────────────────────────────────────────────
const String getUsersUrl = 'api/tenant/users';
const String categoriesUrl = 'api/tenant/categories';
const String productsUrl = 'api/tenant/products';
const String scanResolveUrl = 'api/tenant/scan/resolve';
