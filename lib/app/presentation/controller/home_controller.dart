import 'package:get/get.dart';
import '../../../../core/storage/shared_pref.dart';

class HomeController extends GetxController {
  // ── Navigation ──────────────────────────────────────────────────
  final RxInt currentTabIndex = 0.obs;

  // ── User ────────────────────────────────────────────────────────
  final RxString userName = ''.obs;
  final RxInt notificationCount = 0.obs;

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
  }

  Future<void> _loadUserInfo() async {
    final name = await SharedPref.getUserName();
    if (name != null) {
      userName.value = name;
    }
  }

  Future<void> refreshHome() async {
    await _loadUserInfo();
  }

  void onTabChanged(int index) => currentTabIndex.value = index;

  Future<void> logout() async {
    await SharedPref.clearAll();
    Get.offAllNamed('/login');
  }
}
