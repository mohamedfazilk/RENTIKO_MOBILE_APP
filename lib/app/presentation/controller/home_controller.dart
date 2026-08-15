import 'dart:developer';
import 'package:get/get.dart';
import '../../../../core/storage/shared_pref.dart';
import '../../data/models/site_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';

class HomeController extends GetxController {
  final Api _api = Api();

  // ── Navigation ──────────────────────────────────────────────────
  final RxInt currentTabIndex = 0.obs;

  // ── User ────────────────────────────────────────────────────────
  final RxString userName = ''.obs;
  final RxInt notificationCount = 0.obs;

  // ── Sites Data ──────────────────────────────────────────────────
  final RxList<SiteModel> recentSites = <SiteModel>[].obs;
  final RxBool isLoadingSites = true.obs;
  final RxString selectedSiteFilter = 'ongoing'.obs; // Default to 'ongoing'
  final RxString searchSiteQuery = ''.obs;

  // ── Quick stats ──────────────────────────────────────────────────
  final RxInt activeRentalsCount = 0.obs;
  final RxInt savedItemsCount = 0.obs;
  final RxInt completedRentals = 0.obs;

  // ── Greeting ────────────────────────────────────────────────────
  String get greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String get greetingEmoji {
    final h = DateTime.now().hour;
    if (h < 12) return '☀️';
    if (h < 17) return '👋';
    return '🌙';
  }

  @override
  void onInit() {
    super.onInit();
    _loadUserInfo();
    fetchRecentSites(isRefresh: true);
  }

  Future<void> _loadUserInfo() async {
    final name = await SharedPref.getUserName();
    if (name != null) {
      userName.value = name;
    }
  }

  Future<void> refreshHome() async {
    await Future.wait([_loadUserInfo(), fetchRecentSites(isRefresh: true)]);
  }

  // ── API Fetch Recent Sites ─────────────────────────────────────────
  Future<void> fetchRecentSites({bool isRefresh = false}) async {
    if (isRefresh) {
      isLoadingSites.value = true;
    }

    final queryParams = <String, String>{
      'limit': '20',
      if (selectedSiteFilter.value != 'all') 'status': selectedSiteFilter.value,
      if (searchSiteQuery.value.trim().isNotEmpty)
        'q': searchSiteQuery.value.trim(),
    };

    try {
      final response = await _api.call(
        endPoint: sitesUrl,
        method: Method.get,
        queryParams: queryParams,
        isShowToast: false,
      );

      if (response.success && response.data != null) {
        _parseSitesResponse(response.data);
      } else {
        recentSites.clear();
      }
    } catch (e) {
      log('Error fetching recent sites: $e');
    } finally {
      isLoadingSites.value = false;
    }
  }

  void _parseSitesResponse(dynamic responseData) {
    List itemsList = [];
    if (responseData is List) {
      itemsList = responseData;
    } else if (responseData is Map) {
      if (responseData['items'] is List) {
        itemsList = responseData['items'];
      } else if (responseData['data'] is List) {
        itemsList = responseData['data'];
      } else if (responseData['sites'] is List) {
        itemsList = responseData['sites'];
      }
    }

    final parsedSites = itemsList
        .map((item) => SiteModel.fromJson(item))
        .toList();
    recentSites.assignAll(parsedSites);
  }

  // ── Filtered Sites Getter ──────────────────────────────────────────
  List<SiteModel> get filteredSites {
    return recentSites.where((site) {
      final st = site.status.toLowerCase();
      final isOngoing = st == 'ongoing' || st == 'ready' || st == 'active';

      if (selectedSiteFilter.value == 'ongoing' && !isOngoing) {
        return false;
      } else if (selectedSiteFilter.value != 'all' &&
          selectedSiteFilter.value != 'ongoing' &&
          st != selectedSiteFilter.value.toLowerCase()) {
        return false;
      }

      if (searchSiteQuery.value.trim().isNotEmpty) {
        final query = searchSiteQuery.value.trim().toLowerCase();
        final nameMatch = site.name.toLowerCase().contains(query);
        final customerMatch = (site.customer?.displayName.toLowerCase() ?? '')
            .contains(query);
        final locMatch = (site.eventLocation?.toLowerCase() ?? '').contains(
          query,
        );
        return nameMatch || customerMatch || locMatch;
      }

      return true;
    }).toList();
  }

  int get upcomingSitesCount =>
      recentSites.where((s) => s.status.toLowerCase() == 'upcoming').length;

  int get ongoingSitesCount => recentSites.where((s) {
    final st = s.status.toLowerCase();
    return st == 'ongoing' || st == 'ready' || st == 'active';
  }).length;

  int get completedSitesCount =>
      recentSites.where((s) => s.status.toLowerCase() == 'completed').length;

  void onTabChanged(int index) => currentTabIndex.value = index;

  void updateFilter(String filter) {
    selectedSiteFilter.value = filter;
    fetchRecentSites(isRefresh: true);
  }

  Future<void> logout() async {
    await SharedPref.clearAll();
    Get.offAllNamed('/login');
  }
}
