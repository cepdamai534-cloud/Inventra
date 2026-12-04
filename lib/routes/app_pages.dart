import 'package:get/get.dart';
import '../controllers/dashboard_controller.dart';
import '../pages/login_page.dart';
import '../pages/register_page.dart';
import '../pages/main_shell_page.dart';

// Kelas untuk menampung daftar rute aplikasi STOKPILE
class AppPages {
  // Menentukan halaman pertama kali saat aplikasi dibuka
  static const initial = '/login';

  // Daftar rute (routes) beserta halaman dan controller-nya
  static final routes = [
    GetPage(
      name: '/login',
      page: () => LoginPage(),
      // binding: LoginBinding(), // Aktifkan jika nanti pakai binding
    ),
    GetPage(
      name: '/register',
      page: () => RegisterPage(),
    ),
    GetPage(
      name: '/dashboard',
      page: () => const MainShellPage(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<DashboardController>()) {
          Get.put(DashboardController());
        }
      }),
    ),
  ];
}
