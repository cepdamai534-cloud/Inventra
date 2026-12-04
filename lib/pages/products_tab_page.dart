import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/dashboard_controller.dart';

class ProductsTabPage extends StatelessWidget {
  ProductsTabPage({super.key, DashboardController? controller}) : controller = controller ?? Get.find<DashboardController>();

  final DashboardController controller;

  @override
  Widget build(BuildContext context) => ProductsTabView(controller: controller);
}

class ProductsTabView extends StatefulWidget {
  final DashboardController controller;

  const ProductsTabView({super.key, required this.controller});

  @override
  State<ProductsTabView> createState() => _ProductsTabViewState();
}

class _ProductsTabViewState extends State<ProductsTabView> {
  final TextEditingController _searchController = TextEditingController();
  String _sortBy = 'Stok Terbanyak';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _readString(
    Map<String, dynamic> item,
    List<String> keys, {
    String fallback = '',
  }) {
    for (final key in keys) {
      final val = item[key];
      if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString().trim();
      }
    }
    return fallback;
  }

  int _readInt(
    Map<String, dynamic> item,
    List<String> keys, {
    int fallback = 0,
  }) {
    for (final key in keys) {
      final val = item[key];
      if (val != null) {
        if (val is int) return val;
        if (val is double) return val.toInt();
        final cleaned = val.toString().replaceAll(RegExp(r'[^0-9-]'), '');
        final parsed = int.tryParse(cleaned);
        if (parsed != null) return parsed;
      }
    }
    return fallback;
  }

  double _readDouble(
    Map<String, dynamic> item,
    List<String> keys, {
    double fallback = 0,
  }) {
    for (final key in keys) {
      final val = item[key];
      if (val != null) {
        if (val is num) return val.toDouble();
        final cleaned = val.toString().replaceAll(RegExp(r'[^0-9.]'), '');
        final parsed = double.tryParse(cleaned);
        if (parsed != null) return parsed;
      }
    }
    return fallback;
  }

  String _formatRupiah(double amount) {
    final intVal = amount.round();
    final str = intVal.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return '${intVal < 0 ? '-' : ''}Rp ${buffer.toString()}';
  }

  String? _resolveProductImageUrl(Map<String, dynamic> product) {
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
        // Skip malformed fields and check the remaining supported keys.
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

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (widget.controller.isLoadingProducts.value &&
          widget.controller.products.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }

      final dynamic dynController = widget.controller;
      String errMsg = '';
      try {
        final rawErr = dynController.errorMessage;
        if (rawErr != null) {
          errMsg = rawErr.value.toString();
        }
      } catch (_) {
        errMsg = '';
      }

      if (errMsg.isNotEmpty && widget.controller.products.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  errMsg,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: widget.controller.fetchProducts,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Muat Ulang Produk'),
                ),
              ],
            ),
          ),
        );
      }

      final allItems = widget.controller.products
          .map(
            (e) => e is Map<String, dynamic>
                ? e
                : <String, dynamic>{'name': e.toString()},
          )
          .toList();

      int aktifCount = 0;
      int drafCount = 0;
      int menipisCount = 0;

      for (final item in allItems) {
        final status = _readString(item, [
          'status',
          'visibility',
        ], fallback: 'Aktif').toLowerCase();
        final stock = _readInt(item, ['stock', 'stok', 'qty', 'quantity']);
        if (status.contains('draf') ||
            status.contains('draft') ||
            status.contains('nonaktif')) {
          drafCount++;
        } else {
          aktifCount++;
        }
        if (stock <= 10) {
          menipisCount++;
        }
      }

      final query = _searchController.text.trim().toLowerCase();

      final filteredItems = allItems.where((item) {
        final name = _readString(item, [
          'name',
          'nama',
          'title',
          'product_name',
        ]).toLowerCase();
        final sku = _readString(item, [
          'sku',
          'kode',
          'code',
          'barcode',
        ]).toLowerCase();
        final category = _readString(item, [
          'category',
          'kategori',
        ], fallback: 'Umum').toLowerCase();
        final status = _readString(item, [
          'status',
          'visibility',
        ], fallback: 'Aktif').toLowerCase();
        final stock = _readInt(item, ['stock', 'stok', 'qty', 'quantity']);

        final matchesSearch =
            query.isEmpty ||
            name.contains(query) ||
            sku.contains(query) ||
            category.contains(query);

        if (!matchesSearch) return false;

        if (widget.controller.selectedProductFilter.value == 'Aktif') {
          return !(status.contains('draf') ||
              status.contains('draft') ||
              status.contains('nonaktif'));
        } else if (widget.controller.selectedProductFilter.value == 'Draf') {
          return status.contains('draf') ||
              status.contains('draft') ||
              status.contains('nonaktif');
        } else if (widget.controller.selectedProductFilter.value == 'Stok Menipis') {
          return stock <= 10;
        }
        return true;
      }).toList();

      filteredItems.sort((a, b) {
        if (_sortBy == 'Stok Sedikit') {
          return _readInt(a, [
            'stock',
            'stok',
            'qty',
            'quantity',
          ]).compareTo(_readInt(b, ['stock', 'stok', 'qty', 'quantity']));
        } else if (_sortBy == 'Harga Tertinggi') {
          return _readDouble(b, [
            'price',
            'harga',
            'regular_price',
          ]).compareTo(_readDouble(a, ['price', 'harga', 'regular_price']));
        } else if (_sortBy == 'Nama A-Z') {
          return _readString(a, [
            'name',
            'nama',
            'title',
            'product_name',
          ]).toLowerCase().compareTo(
            _readString(b, [
              'name',
              'nama',
              'title',
              'product_name',
            ]).toLowerCase(),
          );
        }
        return _readInt(b, [
          'stock',
          'stok',
          'qty',
          'quantity',
        ]).compareTo(_readInt(a, ['stock', 'stok', 'qty', 'quantity']));
      });

      final totalFilteredStock = filteredItems.fold<int>(
        0,
        (sum, item) =>
            sum + _readInt(item, ['stock', 'stok', 'qty', 'quantity']),
      );

      return RefreshIndicator(
        onRefresh: widget.controller.fetchProducts,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          children: [
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari nama produk atau SKU...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF64748B)),
                suffixIcon: query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: Color(0xFF1D4ED8),
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterPill('Semua', allItems.length, isAmber: false),
                  const SizedBox(width: 8),
                  _buildFilterPill('Aktif', aktifCount, isAmber: false),
                  const SizedBox(width: 8),
                  _buildFilterPill('Draf', drafCount, isAmber: false),
                  const SizedBox(width: 8),
                  _buildFilterPill('Stok Menipis', menipisCount, isAmber: true),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.tune, size: 18, color: Color(0xFF475569)),
                    SizedBox(width: 8),
                    Text(
                      'KATALOG INVENTARIS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Urutkan: ',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _sortBy,
                          isDense: true,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1D4ED8),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Stok Terbanyak',
                              child: Text('Stok Terbanyak'),
                            ),
                            DropdownMenuItem(
                              value: 'Stok Sedikit',
                              child: Text('Stok Sedikit'),
                            ),
                            DropdownMenuItem(
                              value: 'Harga Tertinggi',
                              child: Text('Harga Tertinggi'),
                            ),
                            DropdownMenuItem(
                              value: 'Nama A-Z',
                              child: Text('Nama A-Z'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _sortBy = val);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (filteredItems.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 40,
                      color: Color(0xFF94A3B8),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Tidak ada produk yang cocok dengan filter/pencarian.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              )
            else
              ...filteredItems.map((item) => _buildProductCard(item)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.assignment_outlined,
                    size: 20,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Menampilkan ${filteredItems.length} dari ${allItems.length} produk',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                  Text(
                    'Total: $totalFilteredStock unit',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: widget.controller.fetchProducts,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D4ED8),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.sync),
                label: const Text(
                  'Sinkronkan Data Produk',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildFilterPill(String label, int count, {required bool isAmber}) {
    final isSelected = widget.controller.selectedProductFilter.value == label;
    final bgColor = isSelected
        ? (isAmber ? const Color(0xFFF59E0B) : const Color(0xFF1D4ED8))
        : (isAmber ? const Color(0xFFFFFBEB) : const Color(0xFFF8FAFC));
    final fgColor = isSelected
        ? Colors.white
        : (isAmber ? const Color(0xFFB45309) : const Color(0xFF475569));
    final badgeBg = isSelected
        ? Colors.white.withValues(alpha: 0.22)
        : (isAmber ? const Color(0xFFFEF3C7) : const Color(0xFFE2E8F0));

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => widget.controller.selectedProductFilter.value = label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : (isAmber ? const Color(0xFFFDE68A) : const Color(0xFFE2E8F0)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isAmber && !isSelected) ...[
              const Icon(Icons.circle, size: 7, color: Color(0xFFD97706)),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: fgColor,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _productInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'PR';
    if (parts.length == 1) {
      final single = parts.first;
      return single.length >= 2
          ? single.substring(0, 2).toUpperCase()
          : single.toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Widget _buildProductThumbnailFallback(String productName) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD0E2FF)),
      ),
      child: Stack(
        children: [
          Center(
            child: Text(
              _productInitials(productName),
              style: const TextStyle(
                color: Color(0xFF1D4ED8),
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          const Positioned(
            right: 4,
            bottom: 4,
            child: Icon(
              Icons.inventory_2_outlined,
              size: 13,
              color: Color(0xFF2563EB),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductThumbnail(Map<String, dynamic> product) {
    final productName = _readString(product, [
      'name',
      'nama',
      'title',
      'product_name',
    ], fallback: 'Produk');
    final imageUrl = _resolveProductImageUrl(product);

    if (imageUrl == null) {
      return _buildProductThumbnailFallback(productName);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 56,
        height: 56,
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
          debugPrint('IMG ERROR ($imageUrl): $error');
          return _buildProductThumbnailFallback(productName);
          },
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              color: const Color(0xFFF3F6FC),
              alignment: Alignment.center,
              child: const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> item) {
    final name = _readString(item, [
      'name',
      'nama',
      'title',
      'product_name',
    ], fallback: 'Produk Tanpa Nama');
    final category = _readString(item, [
      'category',
      'kategori',
    ], fallback: 'KATALOG PRODUK').toUpperCase();
    final sku = _readString(item, [
      'sku',
      'kode',
      'code',
      'barcode',
    ], fallback: '-');
    final location = _readString(item, [
      'rack',
      'rak',
      'location',
      'lokasi',
    ], fallback: 'Gudang Utama');
    final updatedAt = _readString(item, [
      'updated_at',
      'updated_label',
    ], fallback: 'Baru saja');
    final statusRaw = _readString(item, [
      'status',
      'visibility',
    ], fallback: 'Aktif');
    final stock = _readInt(item, ['stock', 'stok', 'qty', 'quantity']);
    final price = _readDouble(item, ['price', 'harga', 'regular_price']);

    final isDraft =
        statusRaw.toLowerCase().contains('draf') ||
        statusRaw.toLowerCase().contains('draft') ||
        statusRaw.toLowerCase().contains('nonaktif');
    final isLowStock = stock <= 10;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProductThumbnail(item),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isDraft
                                ? const Color(0xFFF1F5F9)
                                : const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isDraft ? 'Draf' : 'Aktif',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isDraft
                                  ? const Color(0xFF475569)
                                  : const Color(0xFF15803D),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            sku,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                        Text(
                          '•  $location',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Harga Satuan',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatRupiah(price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isLowStock
                            ? const Color(0xFFFEF3C7)
                            : const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isLowStock
                                ? Icons.warning_amber_rounded
                                : Icons.check_circle_outline,
                            size: 14,
                            color: isLowStock
                                ? const Color(0xFFB45309)
                                : const Color(0xFF15803D),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '$stock unit',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isLowStock
                                    ? const Color(0xFFB45309)
                                    : const Color(0xFF15803D),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isLowStock ? 'Perlu Restok Segera!' : 'Stok Optimal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isLowStock
                            ? const Color(0xFFD97706)
                            : const Color(0xFF16A34A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: Color(0xFFE2E8F0)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Update: $updatedAt',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
              Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: widget.controller.fetchProducts,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Icon(
                        Icons.refresh,
                        size: 16,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () {
                      Get.snackbar(
                        name,
                        'SKU: $sku • Harga: ${_formatRupiah(price)} • Stok: $stock unit',
                        snackPosition: SnackPosition.BOTTOM,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Detail',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

