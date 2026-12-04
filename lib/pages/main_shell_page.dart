import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/dashboard_controller.dart';
import 'dashboard_tab_page.dart';
import 'products_tab_page.dart';
import 'profile_tab_page.dart';
import 'stock_restock_tab_page.dart';

class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  late final DashboardController controller;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<DashboardController>()
        ? Get.find<DashboardController>()
        : Get.put(DashboardController());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DashboardTabPage(
            controller: controller,
            onNavigateToProducts: () => _navigateToProducts(lowStockOnly: false),
            onNavigateToLowStock: () => _navigateToProducts(lowStockOnly: true),
            onOpenProductDetail: (product) =>
                _navigateToProducts(lowStockOnly: true),
          ),
          ProductsTabPage(controller: controller),
          StockRestockTabPage(
            controller: controller,
            onSyncData: controller.fetchProducts,
            onOpenProductDetail: _showProductDetail,
          ),
          ProfileTabPage(controller: controller),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: CustomBottomNavBar(
          currentIndex: _currentIndex,
          onTap: _selectTab,
        ),
      ),
    );
  }

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
    controller.currentTabIndex.value = index;
    controller.tabController.index = index;
    // Ambil ulang data saat Dashboard dibuka agar perubahan yang dibuat di
    // server ketika tab Produk aktif langsung tercermin di kartu ringkasan.
    if (index == 0) {
      controller.fetchProducts();
    }
  }

  void _navigateToProducts({required bool lowStockOnly}) {
    controller.selectedProductFilter.value =
        lowStockOnly ? 'Stok Menipis' : 'Semua';
    setState(() => _currentIndex = 1);
    controller.currentTabIndex.value = 1;
    controller.tabController.index = 1;
  }

  void _showProductDetail(dynamic product) {
    String read(List<String> keys, String fallback) {
      if (product is! Map) return fallback;
      for (final key in keys) {
        final value = product[key];
        if (value != null && value.toString().trim().isNotEmpty) {
          return value.toString().trim();
        }
      }
      return fallback;
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(read(['name', 'nama', 'title', 'product_name'], 'Detail Produk')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('SKU: ${read(['sku', 'kode', 'code', 'barcode'], '-')}'),
            const SizedBox(height: 8),
            Text('Kategori: ${read(['category', 'kategori'], '-')}'),
            const SizedBox(height: 8),
            Text('Stok: ${read(['stock', 'stok', 'qty', 'quantity'], '0')} unit'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends MainShellPage {
  const DashboardPage({super.key});
}

class CustomBottomNavBar extends StatelessWidget {
  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    (label: 'Dashboard', icon: Icons.grid_view_outlined),
    (label: 'Produk', icon: Icons.inventory_2_outlined),
    (label: 'Stok', icon: Icons.warehouse_outlined),
    (label: 'Account', icon: Icons.person_outline),
  ];

  @override
  Widget build(BuildContext context) {
    const activeBlue = Color(0xFF1D4ED8);
    const inactiveGrey = Color(0xFF64748B);

    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(_items.length, (index) {
          final selected = currentIndex == index;
          final color = selected ? activeBlue : inactiveGrey;
          final item = _items[index];

          return Expanded(
            child: InkWell(
              onTap: () => onTap(index),
              child: Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.icon, size: 22, color: color),
                    const SizedBox(height: 4),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: color,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 3,
                      width: 56,
                      decoration: BoxDecoration(
                        color: selected ? activeBlue : Colors.transparent,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
