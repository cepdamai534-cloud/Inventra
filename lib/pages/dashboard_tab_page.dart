import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/dashboard_controller.dart';
import '../widgets/profile_avatar.dart';

class DashboardTabPage extends StatelessWidget {
  const DashboardTabPage({
    super.key,
    required this.controller,
    this.onNavigateToProducts,
    this.onNavigateToLowStock,
    this.onSyncData,
    this.onOpenProductDetail,
  });

  final DashboardController controller;
  final VoidCallback? onNavigateToProducts;
  final VoidCallback? onNavigateToLowStock;
  final Future<void> Function()? onSyncData;
  final void Function(dynamic product)? onOpenProductDetail;

  static const Color primary = Color(0xFF2563EB);
  static const Color background = Color(0xFFF4F7FB);
  static const Color textDark = Color(0xFF172033);
  static const Color textMuted = Color(0xFF64748B);
  static const Color borderColor = Color(0xFFE6ECF4);

  static int _parseStock(dynamic item) {
    if (item == null) return 0;

    dynamic raw;
    if (item is Map) {
      raw = item['stock'] ?? item['stok'] ?? item['qty'] ?? item['quantity'];
    } else {
      try {
        final dynamic dyn = item;
        raw = dyn.stock ?? dyn.stok ?? dyn.qty ?? dyn.quantity;
      } catch (_) {
        raw = null;
      }
    }

    if (raw == null) return 0;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw.toString().trim()) ?? 0;
  }

  static String _readString(dynamic item, List<String> keys, String fallback) {
    if (item == null) return fallback;

    if (item is Map) {
      for (final key in keys) {
        final val = item[key];
        if (val != null && val.toString().trim().isNotEmpty) {
          return val.toString().trim();
        }
      }
      return fallback;
    }

    try {
      final dynamic dyn = item;
      for (final key in keys) {
        dynamic val;
        switch (key) {
          case 'name':
          case 'nama':
          case 'title':
            val = dyn.name;
            break;
          case 'sku':
          case 'code':
            val = dyn.sku;
            break;
          case 'warehouse':
          case 'gudang':
          case 'location':
            val = dyn.warehouse;
            break;
          case 'image':
          case 'image_url':
          case 'thumbnail':
          case 'photo':
            val = dyn.imageUrl;
            break;
        }
        if (val != null && val.toString().trim().isNotEmpty) {
          return val.toString().trim();
        }
      }
    } catch (_) {}

    return fallback;
  }

  // Disamakan dengan ProductsTabPage._resolveProductImageUrl agar kartu
  // ringkasan memakai sumber field dan aturan path yang sama.
  static String? _resolveProductImageUrl(dynamic product) {
    if (product is! Map) return null;
    const candidateKeys = ['image_url', 'image', 'gambar', 'foto', 'thumbnail'];
    String? rawValue;

    for (final key in candidateKeys) {
      try {
        final dynamic value = product[key];
        final dynamic candidate = value is List
            ? (value.isEmpty ? null : value.first)
            : value;
        if (candidate != null && candidate.toString().trim().isNotEmpty) {
          rawValue = candidate.toString().trim();
          break;
        }
      } catch (_) {
        // Skip malformed fields and continue through supported aliases.
      }
    }

    if (rawValue == null) return null;
    if (rawValue.startsWith('http://') || rawValue.startsWith('https://')) {
      return rawValue;
    }

    const baseUrl = 'http://127.0.0.1:8000';
    var normalizedPath = rawValue.replaceAll('\\', '/');
    while (normalizedPath.startsWith('/')) {
      normalizedPath = normalizedPath.substring(1);
    }

    if (normalizedPath.startsWith('storage/')) {
      return '$baseUrl/$normalizedPath';
    }
    return '$baseUrl/storage/$normalizedPath';
  }

  Future<void> _handleSync(BuildContext context) async {
    if (onSyncData != null) {
      await onSyncData!();
      return;
    }

    try {
      final dynamic dynController = controller;
      if (dynController.refreshProducts != null) {
        await dynController.refreshProducts();
      } else if (dynController.fetchProducts != null) {
        await dynController.fetchProducts();
      } else if (dynController.loadDashboard != null) {
        await dynController.loadDashboard();
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sinkronisasi data diperbarui.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _handleGoToProducts(BuildContext context, {bool lowStockOnly = false}) {
    if (lowStockOnly && onNavigateToLowStock != null) {
      onNavigateToLowStock!();
      return;
    }
    if (!lowStockOnly && onNavigateToProducts != null) {
      onNavigateToProducts!();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          lowStockOnly
              ? 'Buka tab Produk untuk melihat item stok menipis.'
              : 'Buka tab Produk untuk mengelola katalog.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Obx(() {
          final name = controller.username.value.trim().isEmpty
              ? 'damai'
              : controller.username.value.trim();

          final email = controller.email.value.trim().isEmpty
              ? 'damai@gmail.com'
              : controller.email.value.trim();

          final lowStockItems = controller.products.where((item) {
            final stock = _parseStock(item);
            return stock > 0 && stock <= 10;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              // Greeting Card
              _GreetingCard(
                name: name,
                email: email,
                avatarPath: controller.profileAvatarPath,
              ),

              const SizedBox(height: 20),

              // Section Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Text(
                      'Ringkasan Data',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: textDark,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: primary,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Realtime',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Statistics Grid (2x2)
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.32,
                children: [
                  _SummaryCard(
                    label: 'Total Katalog',
                    value: '${controller.products.length}',
                    icon: Icons.inventory_2_outlined,
                    accentColor: primary,
                    badgeBgColor: const Color(0xFFEFF6FF),
                  ),
                  _SummaryCard(
                    label: 'Total Stok',
                    value: '${controller.totalStock}',
                    icon: Icons.layers_outlined,
                    accentColor: const Color(0xFF0891B2),
                    badgeBgColor: const Color(0xFFE6F7FB),
                  ),
                  _SummaryCard(
                    label: 'Perlu Restok',
                    value: '${controller.productsNeedingRestock}',
                    icon: Icons.warning_amber_rounded,
                    accentColor: const Color(0xFFD97706),
                    badgeBgColor: const Color(0xFFFFF7E6),
                  ),
                  _SummaryCard(
                    label: 'Habis / OOS',
                    value: '${controller.outOfStockProducts}',
                    icon: Icons.remove_shopping_cart_outlined,
                    accentColor: const Color(0xFFDC2626),
                    badgeBgColor: const Color(0xFFFFEEEE),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // Quick Actions
              const Text(
                'Aksi Cepat',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: textDark,
                  letterSpacing: -0.3,
                ),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _QuickActionTile(
                      label: 'Kelola Produk',
                      icon: Icons.inventory_2_outlined,
                      iconColor: primary,
                      bgColor: Colors.white,
                      borderColor: borderColor,
                      onTap: () => _handleGoToProducts(context, lowStockOnly: false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickActionTile(
                      label: 'Sinkronkan',
                      icon: Icons.sync_rounded,
                      iconColor: const Color(0xFF0891B2),
                      bgColor: Colors.white,
                      borderColor: borderColor,
                      onTap: () => _handleSync(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickActionTile(
                      label: 'Stok Menipis',
                      icon: Icons.error_outline_rounded,
                      iconColor: const Color(0xFFD97706),
                      bgColor: const Color(0xFFFFFBF2),
                      borderColor: const Color(0xFFFDE68A),
                      onTap: () => _handleGoToProducts(context, lowStockOnly: true),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // Urgent Restock Section
              Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Perlu Restok Segera',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: textDark,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3CD),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${lowStockItems.length} Produk',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              if (lowStockItems.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderColor),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        color: Color(0xFF16A34A),
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Semua stok produk berada di atas ambang batas restok.',
                          style: TextStyle(
                            fontSize: 13,
                            color: textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...lowStockItems.map((product) {
                  final title = _readString(
                    product,
                    ['name', 'nama', 'title'],
                    'Produk Tanpa Nama',
                  );
                  final sku = _readString(
                    product,
                    ['sku', 'code'],
                    '-',
                  );
                  final warehouse = _readString(
                    product,
                    ['warehouse', 'gudang', 'location'],
                    'Gudang Utama',
                  );
                  final imageUrl = _resolveProductImageUrl(product) ?? '';
                  final stock = _parseStock(product);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _LowStockItemCard(
                      title: title,
                      subtitle: '$sku • $warehouse',
                      stock: stock,
                      imageUrl: imageUrl,
                      onView: () {
                        if (onOpenProductDetail != null) {
                          onOpenProductDetail!(product);
                        } else {
                          _handleGoToProducts(context, lowStockOnly: true);
                        }
                      },
                    ),
                  );
                }),
            ],
          );
        }),
      ),
    );
  }
}

// ======================================================
// GREETING CARD
// ======================================================

class _GreetingCard extends StatelessWidget {
  const _GreetingCard({
    required this.name,
    required this.email,
    required this.avatarPath,
  });

  final String name;
  final String email;
  final String? avatarPath;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: DashboardTabPage.borderColor,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF64748B).withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          ProfileAvatar(name: name, imagePath: avatarPath, size: 58),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, $name!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: DashboardTabPage.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: DashboardTabPage.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// SUMMARY CARD
// ======================================================

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
    required this.badgeBgColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;
  final Color badgeBgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: DashboardTabPage.borderColor,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF64748B).withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: badgeBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 19,
              color: accentColor,
            ),
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: DashboardTabPage.textDark,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: DashboardTabPage.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// QUICK ACTION TILE
// ======================================================

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: DashboardTabPage.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================
// LOW STOCK ITEM CARD
// ======================================================

class _LowStockItemCard extends StatelessWidget {
  const _LowStockItemCard({
    required this.title,
    required this.subtitle,
    required this.stock,
    required this.imageUrl,
    required this.onView,
  });

  final String title;
  final String subtitle;
  final int stock;
  final String imageUrl;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: DashboardTabPage.borderColor),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 48,
              height: 48,
              color: const Color(0xFFF1F5F9),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.inventory_2_outlined,
                        color: DashboardTabPage.textMuted,
                        size: 22,
                      ),
                    )
                  : const Icon(
                      Icons.inventory_2_outlined,
                      color: DashboardTabPage.textMuted,
                      size: 22,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: DashboardTabPage.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: DashboardTabPage.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$stock Unit',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFFD97706),
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onView,
            style: TextButton.styleFrom(
              backgroundColor: const Color(0xFFEFF6FF),
              foregroundColor: DashboardTabPage.primary,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Lihat',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
