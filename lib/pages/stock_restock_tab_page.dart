import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/dashboard_controller.dart';

class StockRestockTabPage extends StatefulWidget {
  static const Color primary = Color(0xFF2563EB);
  static const Color background = Color(0xFFF4F7FB);
  static const Color textDark = Color(0xFF172033);
  static const Color textMuted = Color(0xFF64748B);
  static const Color borderColor = Color(0xFFE6ECF4);

  const StockRestockTabPage({
    super.key,
    required this.controller,
    this.onSyncData,
    this.onRestockSubmit,
    this.onOpenProductDetail,
    this.lowStockThreshold = 10,
  });

  final DashboardController controller;
  final Future<void> Function()? onSyncData;
  final Future<bool> Function(dynamic product, int addedQty, String note)?
      onRestockSubmit;
  final void Function(dynamic product)? onOpenProductDetail;
  final int lowStockThreshold;

  @override
  State<StockRestockTabPage> createState() => _StockRestockTabPageState();
}

enum _StockFilter { all, needsRestock, outOfStock }

class _StockRestockTabPageState extends State<StockRestockTabPage> {
  static const Color primary = Color(0xFF2563EB);
  static const Color background = Color(0xFFF4F7FB);
  static const Color textDark = Color(0xFF172033);
  static const Color textMuted = Color(0xFF64748B);
  static const Color borderColor = Color(0xFFE6ECF4);

  _StockFilter _selectedFilter = _StockFilter.all;
  bool _isSyncing = false;

  static int _parseStock(dynamic item) {
    if (item == null) return 0;
    if (item is! Map) return 0;

    for (final key in [
      'stock', 'stok', 'qty', 'quantity', 'stock_quantity', 'jumlah_stok',
    ]) {
      final raw = item[key];
      if (raw == null) continue;
      if (raw is num) return raw.toInt();

      final text = raw.toString().trim();
      final integer = int.tryParse(text);
      if (integer != null) return integer;
      if (RegExp(r'^-?\d{1,3}([.,]\d{3})+$').hasMatch(text)) {
        final grouped = int.tryParse(text.replaceAll(RegExp(r'[.,]'), ''));
        if (grouped != null) return grouped;
      }
      final decimal = double.tryParse(text.replaceAll(',', '.'));
      if (decimal != null) return decimal.toInt();
    }
    return 0;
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
          case 'category':
          case 'kategori':
            val = dyn.category;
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
          case 'image_url':
          case 'image':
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

  String _resolveImageUrl(dynamic item) {
    if (item is! Map) return '';
    const keys = ['image_url', 'image', 'gambar', 'foto', 'thumbnail'];
    String? rawUrl;
    for (final key in keys) {
      final value = item[key];
      final candidate = value is List
          ? (value.isEmpty ? null : value.first)
          : value;
      if (candidate != null && candidate.toString().trim().isNotEmpty) {
        rawUrl = candidate.toString().trim();
        break;
      }
    }
    if (rawUrl == null) return '';
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }

    var path = rawUrl.replaceAll('\\', '/');
    while (path.startsWith('/')) {
      path = path.substring(1);
    }
    const serverRoot = 'http://127.0.0.1:8000';
    return path.startsWith('storage/')
        ? '$serverRoot/$path'
        : '$serverRoot/storage/$path';
  }

  void _applyLocalStockIncrement(dynamic product, int addedQty) {
    final current = _parseStock(product);
    final updated = current + addedQty;

    if (product is Map) {
      const stockKeys = [
        'stock', 'stok', 'qty', 'quantity', 'stock_quantity', 'jumlah_stok',
      ];
      final field = stockKeys.firstWhere(
        product.containsKey,
        orElse: () => 'stock',
      );
      product[field] = updated;
      widget.controller.products.refresh();
      return;
    }
  }

  Future<void> _handleSync() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);

    try {
      if (widget.onSyncData != null) {
        await widget.onSyncData!();
      } else {
        await widget.controller.fetchProducts();
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _openRestockDialog(dynamic product) async {
    final title = _readString(
      product,
      ['name', 'nama', 'title'],
      'Produk',
    );
    final currentStock = _parseStock(product);
    final qtyController = TextEditingController(text: '10');
    final noteController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: borderColor),
          ),
          title: Text(
            'Restok • $title',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textDark,
            ),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stok saat ini: $currentStock unit (Target minimum: ${widget.lowStockThreshold} unit)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: qtyController,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Jumlah Tambah Stok (Unit)',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: borderColor),
                    ),
                  ),
                  validator: (val) {
                    final parsed = int.tryParse((val ?? '').trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Masukkan jumlah unit lebih dari 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: noteController,
                  decoration: InputDecoration(
                    labelText: 'Catatan (Opsional)',
                    hintText: 'Contoh: Restok batch gudang',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: borderColor),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Batal',
                style: TextStyle(color: textMuted, fontWeight: FontWeight.w600),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final addedQty = int.parse(qtyController.text.trim());
                final note = noteController.text.trim();

                bool success = true;
                if (widget.onRestockSubmit != null) {
                  success = await widget.onRestockSubmit!(
                    product,
                    addedQty,
                    note,
                  );
                } else {
                  _applyLocalStockIncrement(product, addedQty);
                }

                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, success);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Simpan Restok',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stok "$title" berhasil diperbarui.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Obx(() {
          final allItems = widget.controller.products.toList();

          final needsRestockItems = allItems.where((item) {
            final stock = _parseStock(item);
            return stock > 0 && stock <= widget.lowStockThreshold;
          }).toList();

          final outOfStockItems = allItems.where((item) {
            return _parseStock(item) <= 0;
          }).toList();

          final filteredItems = switch (_selectedFilter) {
            _StockFilter.all => allItems,
            _StockFilter.needsRestock => needsRestockItems,
            _StockFilter.outOfStock => outOfStockItems,
          };

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Stok & Restok',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: textDark,
                            letterSpacing: -0.4,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Pantau ambang batas minimum dan pengadaan barang',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  TextButton.icon(
                    onPressed: _isSyncing ? null : _handleSync,
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: borderColor),
                      ),
                    ),
                    icon: _isSyncing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded, size: 17),
                    label: const Text(
                      'Sinkronkan',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Two Summary Cards
              Row(
                children: [
                  Expanded(
                    child: _RestockSummaryBox(
                      title: 'Perlu Restok Segera',
                      countText: '${needsRestockItems.length} SKU',
                      badgeText: 'Batas ≤ ${widget.lowStockThreshold}',
                      accentColor: const Color(0xFFD97706),
                      bgColor: const Color(0xFFFFFBF2),
                      badgeBg: const Color(0xFFFFF3CD),
                      icon: Icons.warning_amber_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _RestockSummaryBox(
                      title: 'Habis / OOS',
                      countText: '${outOfStockItems.length} SKU',
                      badgeText: 'Stok 0 Unit',
                      accentColor: const Color(0xFFDC2626),
                      bgColor: const Color(0xFFFFFAFA),
                      badgeBg: const Color(0xFFFEE2E2),
                      icon: Icons.remove_shopping_cart_outlined,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterPill(
                      label: 'Semua (${allItems.length})',
                      selected: _selectedFilter == _StockFilter.all,
                      onTap: () =>
                          setState(() => _selectedFilter = _StockFilter.all),
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: 'Perlu Restok (${needsRestockItems.length})',
                      selected: _selectedFilter == _StockFilter.needsRestock,
                      onTap: () => setState(
                        () => _selectedFilter = _StockFilter.needsRestock,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: 'Habis / OOS (${outOfStockItems.length})',
                      selected: _selectedFilter == _StockFilter.outOfStock,
                      onTap: () => setState(
                        () => _selectedFilter = _StockFilter.outOfStock,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Product Stock List
              if (filteredItems.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderColor),
                  ),
                  child: const Center(
                    child: Text(
                      'Tidak ada produk pada kategori filter ini.',
                      style: TextStyle(fontSize: 13.5, color: textMuted),
                    ),
                  ),
                )
              else
                ...filteredItems.map((product) {
                  final title = _readString(
                    product,
                    ['name', 'nama', 'title'],
                    'Produk Tanpa Nama',
                  );
                  final category = _readString(
                    product,
                    ['category', 'kategori'],
                    'KATALOG',
                  ).toUpperCase();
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
                  final imageUrl = _resolveImageUrl(product);
                  final stock = _parseStock(product);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _StockItemCard(
                      title: title,
                      category: category,
                      subtitle: '$sku • $warehouse',
                      stock: stock,
                      threshold: widget.lowStockThreshold,
                      imageUrl: imageUrl,
                      onRestock: () => _openRestockDialog(product),
                      onDetail: widget.onOpenProductDetail != null
                          ? () => widget.onOpenProductDetail!(product)
                          : null,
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

class _RestockSummaryBox extends StatelessWidget {
  const _RestockSummaryBox({
    required this.title,
    required this.countText,
    required this.badgeText,
    required this.accentColor,
    required this.bgColor,
    required this.badgeBg,
    required this.icon,
  });

  final String title;
  final String countText;
  final String badgeText;
  final Color accentColor;
  final Color bgColor;
  final Color badgeBg;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StockRestockTabPage.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: StockRestockTabPage.textMuted,
                  ),
                ),
              ),
              Icon(icon, size: 18, color: accentColor),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            countText,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: StockRestockTabPage.textDark,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? StockRestockTabPage.primary : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? StockRestockTabPage.primary
                  : StockRestockTabPage.borderColor,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : StockRestockTabPage.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _StockItemCard extends StatelessWidget {
  const _StockItemCard({
    required this.title,
    required this.category,
    required this.subtitle,
    required this.stock,
    required this.threshold,
    required this.imageUrl,
    required this.onRestock,
    this.onDetail,
  });

  final String title;
  final String category;
  final String subtitle;
  final int stock;
  final int threshold;
  final String imageUrl;
  final VoidCallback onRestock;
  final VoidCallback? onDetail;

  @override
  Widget build(BuildContext context) {
    final bool isOutOfStock = stock <= 0;
    final bool isLow = stock > 0 && stock <= threshold;

    final Color statusColor = isOutOfStock
        ? const Color(0xFFDC2626)
        : isLow
            ? const Color(0xFFD97706)
            : const Color(0xFF16A34A);

    final Color statusBg = isOutOfStock
        ? const Color(0xFFFFEEEE)
        : isLow
            ? const Color(0xFFFFF7E6)
            : const Color(0xFFDCFCE7);

    final String statusLabel = isOutOfStock
        ? 'Habis / OOS'
        : isLow
            ? 'Perlu Restok Segera!'
            : 'Stok Optimal';

    final double progress =
        threshold <= 0 ? 1.0 : (stock / threshold).clamp(0.0, 1.0).toDouble();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StockRestockTabPage.borderColor),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 56,
                  height: 56,
                  color: const Color(0xFFF1F5F9),
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.inventory_2_outlined,
                            color: StockRestockTabPage.textMuted,
                            size: 24,
                          ),
                        )
                      : const Icon(
                          Icons.inventory_2_outlined,
                          color: StockRestockTabPage.textMuted,
                          size: 24,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: StockRestockTabPage.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: StockRestockTabPage.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: StockRestockTabPage.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$stock unit',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Ambang Batas Minimum',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: StockRestockTabPage.textMuted,
                  ),
                ),
              ),
              Text(
                '$stock / $threshold unit target',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: StockRestockTabPage.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onRestock,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: StockRestockTabPage.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_circle_outline, size: 17),
                  label: const Text(
                    '+ Restok',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (onDetail != null) ...[
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: onDetail,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: StockRestockTabPage.textDark,
                    side: const BorderSide(color: StockRestockTabPage.borderColor),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Detail',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
