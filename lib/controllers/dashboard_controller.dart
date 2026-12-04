import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;

// Sesuaikan lokasi file model jika Anda menaruhnya di folder lain, misal '../models/dashboard_model.dart'
import '../binding/dashboard.dart';

class DashboardController extends GetxController
    with GetSingleTickerProviderStateMixin {
  final tmp = GetStorage();

  var token = ''.obs;
  var username = ''.obs;
  var email = ''.obs;

  final isLoading = false.obs;
  final totalUser = 0.obs;
  final totalRuangan = 0.obs;
  final totalBooking = 0.obs;
  final tersedia = 0.obs;

  // Data produk dari web Laravel
  final products = [].obs;
  final RxBool isLoadingProducts = false.obs;
  final RxString selectedProductFilter = 'Semua'.obs;

  // Ringkasan selalu diturunkan dari koleksi produk yang dipakai tab Produk.
  // Dukungan alias mengikuti field yang sudah dipakai UI produk dan API umum Laravel.
  static const List<String> _stockKeys = [
    'stock', 'stok', 'qty', 'quantity', 'stock_quantity', 'jumlah_stok',
  ];

  int get totalStock => products.fold<int>(
    0,
    (sum, product) => sum + _readStock(product),
  );

  int get productsNeedingRestock => products
      .where((product) {
        final stock = _readStock(product);
        return stock > 0 && stock <= 10;
      })
      .length;

  int get outOfStockProducts => products
      .where((product) => _readStock(product) <= 0)
      .length;

  int _readStock(dynamic product) {
    if (product is! Map) return 0;
    for (final key in _stockKeys) {
      final value = product[key];
      if (value == null) continue;
      if (value is num) return value.toInt();
      final text = value.toString().trim();
      if (text.isEmpty) continue;
      final parsed = int.tryParse(text);
      if (parsed != null) return parsed;
      if (RegExp(r'^-?\d{1,3}([.,]\d{3})+$').hasMatch(text)) {
        final grouped = int.tryParse(text.replaceAll(RegExp(r'[.,]'), ''));
        if (grouped != null) return grouped;
      }
      final decimal = double.tryParse(text.replaceAll(',', '.'));
      if (decimal != null) return decimal.toInt();
    }
    return 0;
  }

  // Data user dari endpoint /api/user
  final RxMap<String, dynamic> userProfile = <String, dynamic>{}.obs;
  final RxBool isLoadingUser = false.obs;

  static const List<String> _avatarKeys = [
    'avatar_url',
    'avatar',
    'photo_url',
    'photo',
    'profile_photo_url',
    'profile_photo_path',
    'profile_image',
    'image',
    'foto',
    'picture',
  ];

  String? get profileAvatarPath =>
      _readAvatarValue(userProfile) ?? tmp.read('profile_avatar')?.toString();

  String? _readAvatarValue(Map<dynamic, dynamic> profile) {
    for (final key in _avatarKeys) {
      final value = profile[key];
      if (value is Map) {
        for (final nestedKey in ['url', 'path', 'original', 'image_url']) {
          final nestedValue = value[nestedKey]?.toString().trim();
          if (nestedValue != null && nestedValue.isNotEmpty) return nestedValue;
        }
      } else {
        final path = value?.toString().trim();
        if (path != null && path.isNotEmpty) return path;
      }
    }
    return null;
  }

  // Tab Bar GetX (minimal 3 tab)
  late TabController tabController;
  final RxInt currentTabIndex = 0.obs;

  // Ganti 127.0.0.1 dengan 10.0.2.2 jika dijalankan di Emulator Android
  final String baseUrl = 'http://127.0.0.1:8000/api';

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 4, vsync: this);
    tabController.addListener(() {
      if (!tabController.indexIsChanging) {
        currentTabIndex.value = tabController.index;
      }
    });

    reloadSessionAndData();
  }

  Map<String, String> _authHeaders() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer ${token.value}',
    };
  }

  Future<void> reloadSessionAndData() async {
    token.value = tmp.read('token')?.toString() ?? '';
    username.value = tmp.read('name')?.toString() ?? '';
    email.value = tmp.read('email')?.toString() ?? '';

    if (token.value.isEmpty) {
      isLoading.value = false;
      return;
    }

    await Future.wait([
      dashboard(),
      fetchProducts(),
      fetchUserProfile(),
    ]);
  }

  Future<void> dashboard() async {
    if (token.value.isEmpty) {
      isLoading.value = false;
      return;
    }
    if (isLoading.value) return;

    isLoading.value = true;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/dashboard'),
        headers: _authHeaders(),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseBody = json.decode(response.body);
        DashboardModel data = DashboardModel.fromJson(responseBody);

        totalUser.value = data.totalUser;
        totalRuangan.value = data.totalRuangan;
        totalBooking.value = data.totalBooking;
        tersedia.value = data.ruanganTersedia;
      } else if (response.statusCode == 401) {
        Get.snackbar(
          'Sesi Berakhir',
          'Silakan login ulang untuk mengakses dashboard.',
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        Get.snackbar(
          'Gagal',
          'Gagal memuat data dashboard (${response.statusCode})',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Terjadi kesalahan jaringan: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchProducts() async {
    if (token.value.isEmpty) return;
    if (isLoadingProducts.value) return;

    isLoadingProducts.value = true;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products'),
        headers: _authHeaders(),
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        final dynamic payload = decoded is Map ? decoded['data'] : decoded;
        // Laravel dapat mengembalikan list langsung, {data: [...]}, atau
        // paginator {data: {data: [...]}}.
        final dynamic rawList = payload is Map ? payload['data'] : payload;

        products.assignAll(
          (rawList is List ? rawList : const <dynamic>[])
              .whereType()
              .map((e) => Map<String, dynamic>.from(e))
              .toList(),
        );
      }
    } catch (_) {
      // Penanganan error jaringan bisa disesuaikan sesuai kebutuhan tampilan
    } finally {
      isLoadingProducts.value = false;
    }
  }

  Future<void> fetchUserProfile() async {
    if (token.value.isEmpty) return;

    isLoadingUser.value = true;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/user'),
        headers: _authHeaders(),
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) {
          final Map<String, dynamic> profileData =
              decoded['user'] is Map<String, dynamic>
                  ? Map<String, dynamic>.from(decoded['user'])
                  : (decoded['data'] is Map<String, dynamic>
                      ? Map<String, dynamic>.from(decoded['data'])
                      : Map<String, dynamic>.from(decoded));

          userProfile.assignAll(profileData);

          final avatarPath = _readAvatarValue(profileData);
          if (avatarPath != null) {
            tmp.write('profile_avatar', avatarPath);
          } else {
            // Respons profil yang berhasil tanpa avatar tidak boleh memakai
            // foto lama dari sesi sebelumnya.
            tmp.remove('profile_avatar');
          }

          if (profileData['name'] != null) {
            username.value = profileData['name'].toString();
            tmp.write('name', username.value);
          }
          if (profileData['email'] != null) {
            email.value = profileData['email'].toString();
            tmp.write('email', email.value);
          }
        }
      }
    } catch (_) {
      // Penanganan error jaringan bisa disesuaikan sesuai kebutuhan tampilan
    } finally {
      isLoadingUser.value = false;
    }
  }

  void logout() {
    tmp.erase();
    token.value = '';
    username.value = '';
    email.value = '';
    userProfile.clear();
    Get.offAllNamed('/login');
  }

  @override
  void onClose() {
    tabController.dispose();
    super.onClose();
  }
}
