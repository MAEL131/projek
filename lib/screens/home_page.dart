import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/category_service.dart';
import '../services/product_service.dart';
import '../widgets/cart_button.dart';
import '../widgets/featured_carousel.dart';
import '../widgets/product_card.dart';
import 'favorites_page.dart';
import 'manage_categories_page.dart';
import 'product_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _link = Color(0xFF2B7F8A); // warna tautan "Belanja semua"
  static const _icons = <IconData>[
    Icons.checkroom_outlined,
    Icons.shopping_bag_outlined,
    Icons.directions_run,
    Icons.watch_outlined,
    Icons.spa_outlined,
    Icons.child_care_outlined,
    Icons.eco_outlined,
    Icons.fitness_center,
  ];

  final _service = ProductService();
  late final Stream<List<ProductCategory>> _catStream =
      CategoryService.instance.stream();
  late final Stream<List<Product>> _prodStream = _service.streamAll();
  final _subScroll = ScrollController();

  String _query = '';
  String _category = 'Semua';
  String _sub = ''; // filter sub-kategori ('' = semua)
  String _brand = ''; // filter brand ('' = semua)
  String _preview = ''; // sub-kategori yang sedang dilihat di panel
  bool _menuOpen = false;
  String _sort = 'az'; // az | low | high
  int? _min;
  int? _max;

  bool get _priceActive => _min != null || _max != null;

  @override
  void initState() {
    super.initState();
    // Mengisi kategori awal kalau masih kosong.
    CategoryService.instance.seedIfEmpty().catchError((_) {});
  }

  @override
  void dispose() {
    _subScroll.dispose();
    super.dispose();
  }

  List<Product> _apply(List<Product> all) {
    final l = all.where((p) {
      if (!p.name.toLowerCase().contains(_query)) return false;
      if (_category != 'Semua' && p.category != _category) return false;
      if (_sub.isNotEmpty && p.subcategory != _sub) return false;
      if (_brand.isNotEmpty && p.brand.trim() != _brand) return false;
      if (_min != null && p.price < _min!) return false;
      if (_max != null && p.price > _max!) return false;
      return true;
    }).toList();
    if (_sort == 'low') {
      l.sort((a, b) => a.price.compareTo(b.price));
    } else if (_sort == 'high') {
      l.sort((a, b) => b.price.compareTo(a.price));
    }
    return l;
  }

  Future<void> _openFilter() async {
    final r = await showModalBottomSheet<List<int?>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _PriceFilterSheet(min: _min, max: _max),
    );
    if (r != null) {
      setState(() {
        _min = r[0];
        _max = r[1];
      });
    }
  }

  void _openManage() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ManageCategoriesPage()),
      );

  void _tapCategory(String name) {
    setState(() {
      if (name == 'Semua') {
        _category = 'Semua';
        _sub = '';
        _brand = '';
        _preview = '';
        _menuOpen = false;
      } else if (_category == name) {
        _menuOpen = !_menuOpen; // ketuk lagi = buka/tutup panel
      } else {
        _category = name;
        _sub = '';
        _brand = '';
        _preview = '';
        _menuOpen = true;
      }
    });
  }

  /// Terapkan filter dari panel lalu tutup panel.
  void _choose({String sub = '', String brand = ''}) {
    setState(() {
      _sub = sub;
      _brand = brand;
      _menuOpen = false;
    });
  }

  Widget _linkText(String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        text,
        style: const TextStyle(
            color: _link, fontWeight: FontWeight.w600, fontSize: 14),
      ),
    );
  }

  /// Tab kategori: teks huruf besar, yang dipilih bergaris bawah.
  Widget _categoryTabs(List<String> names) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 44,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: cs.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.only(left: 16),
              scrollDirection: Axis.horizontal,
              itemCount: names.length,
              separatorBuilder: (_, __) => const SizedBox(width: 22),
              itemBuilder: (_, i) {
                final selected = _category == names[i];
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _tapCategory(names[i]),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: selected ? cs.onSurface : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          names[i].toUpperCase(),
                          style: TextStyle(
                            fontSize: 13,
                            letterSpacing: 0.5,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                            color:
                                selected ? cs.onSurface : cs.onSurfaceVariant,
                          ),
                        ),
                        if (selected && i != 0)
                          Icon(
                            _menuOpen
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            size: 18,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          IconButton(
            tooltip: 'Kelola kategori',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: _openManage,
          ),
        ],
      ),
    );
  }

  /// Panel sub-kategori ala Zalora.
  Widget _subMenu(
      ProductCategory top, List<ProductCategory> subs, List<Product> products) {
    final cs = Theme.of(context).colorScheme;
    final active = subs.isEmpty
        ? null
        : subs.firstWhere((s) => s.name == _preview,
            orElse: () => subs.first);
    final bodyH = (MediaQuery.of(context).size.height * 0.4)
        .clamp(200.0, 320.0)
        .toDouble();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
              color: Colors.black26, blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  top.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w300),
                ),
              ),
              const SizedBox(width: 14),
              _linkText('Belanja semua', () => _choose()),
              const Spacer(),
              IconButton(
                tooltip: 'Edit kategori',
                icon: const Icon(Icons.edit_outlined),
                onPressed: _openManage,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (active == null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8, right: 8),
              child: Text(
                'Belum ada sub-kategori. Ketuk ikon pensil untuk menambah.',
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
            )
          else
            SizedBox(
              height: bodyH,
              child: _subMenuBody(top, subs, active, products),
            ),
        ],
      ),
    );
  }

  Widget _subMenuBody(ProductCategory top, List<ProductCategory> subs,
      ProductCategory active, List<Product> products) {
    final inSub = products
        .where((p) => p.category == top.name && p.subcategory == active.name)
        .toList();

    // Brand yang paling banyak dipakai di sub-kategori ini.
    final counts = <String, int>{};
    for (final p in inSub) {
      final b = p.brand.trim();
      if (b.isEmpty) continue;
      counts[b] = (counts[b] ?? 0) + 1;
    }
    final brands = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 720;
        final leftW = wide ? 280.0 : c.maxWidth * 0.42;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: leftW, child: _subList(subs, active)),
            const SizedBox(width: 16),
            Expanded(
              child: _subDetail(top, subs, active, inSub, brands, wide),
            ),
          ],
        );
      },
    );
  }

  /// Kolom kiri: daftar sub-kategori dengan ikon.
  Widget _subList(List<ProductCategory> subs, ProductCategory active) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Scrollbar(
        controller: _subScroll,
        thumbVisibility: true,
        child: ListView.builder(
          controller: _subScroll,
          itemCount: subs.length,
          itemBuilder: (_, i) {
            final s = subs[i];
            final sel = s.name == active.name;
            return InkWell(
              onTap: () => setState(() => _preview = s.name),
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: sel ? cs.surface : Colors.transparent,
                  border: Border(
                    left: BorderSide(
                      color: sel ? cs.onSurface : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(_icons[i % _icons.length], size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _listItem(String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  Widget _sectionTitle(IconData icon, String title, {VoidCallback? onLink}) {
    return Row(
      children: [
        Icon(icon, size: 22),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
        if (onLink != null) ...[
          const SizedBox(width: 12),
          _linkText('Belanja semua', onLink),
        ],
      ],
    );
  }

  /// Kolom kanan: isi sub-kategori + "Brand Paling Top".
  Widget _subDetail(
    ProductCategory top,
    List<ProductCategory> subs,
    ProductCategory active,
    List<Product> inSub,
    List<String> brands,
    bool wide,
  ) {
    final grey = Theme.of(context).colorScheme.onSurfaceVariant;
    final idx = subs.indexWhere((s) => s.id == active.id);

    final productsCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          _icons[(idx < 0 ? 0 : idx) % _icons.length],
          active.name,
          onLink: () => _choose(sub: active.name),
        ),
        const SizedBox(height: 10),
        if (inSub.isEmpty)
          Text('Belum ada produk', style: TextStyle(color: grey))
        else
          for (final p in inSub.take(6))
            _listItem(p.name, () {
              setState(() => _menuOpen = false);
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => ProductDetailPage(product: p)),
              );
            }),
      ],
    );

    final brandsCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.storefront_outlined, 'Brand Paling Top'),
        const SizedBox(height: 10),
        if (brands.isEmpty)
          Text('Belum ada brand', style: TextStyle(color: grey))
        else
          for (final b in brands.take(7))
            _listItem(b, () => _choose(sub: active.name, brand: b)),
      ],
    );

    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: SingleChildScrollView(child: productsCol)),
          const SizedBox(width: 24),
          Expanded(child: SingleChildScrollView(child: brandsCol)),
        ],
      );
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [productsCol, const SizedBox(height: 20), brandsCol],
      ),
    );
  }

  Widget _grid(AsyncSnapshot<List<Product>> snap) {
    if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
    if (!snap.hasData) return const Center(child: CircularProgressIndicator());
    final all = snap.data!;
    final list = _apply(all);
    if (list.isEmpty) {
      return const Center(child: Text('Produk tidak ditemukan'));
    }

    // Produk Unggulan hanya tampil di Beranda awal (tanpa filter / pencarian).
    final showFeatured = _category == 'Semua' &&
        _query.isEmpty &&
        !_priceActive &&
        _sub.isEmpty &&
        _brand.isEmpty;

    // Yang ditandai penjual; kalau belum ada, pakai produk yang stoknya masih ada.
    var featured = all.where((p) => p.featured).toList();
    if (featured.isEmpty) {
      featured = all.where((p) => !p.soldOut).take(8).toList();
    }
    final hasFeatured = showFeatured && featured.isNotEmpty;

    return CustomScrollView(
      slivers: [
        if (hasFeatured)
          SliverToBoxAdapter(child: FeaturedCarousel(products: featured)),
        if (hasFeatured)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Text('Semua Produk',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.74,
            ),
            delegate: SliverChildBuilderDelegate(
              // Beranda hanya untuk melihat: tanpa tombol Keranjang.
              (_, i) => ProductCard(product: list[i], showCart: false),
              childCount: list.length,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text(
          'VGLS',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w300,
            letterSpacing: 8,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Favorit',
            icon: const Icon(Icons.favorite_border),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FavoritesPage()),
            ),
          ),
          const CartButton(),
        ],
      ),
      body: StreamBuilder<List<Product>>(
        stream: _prodStream,
        builder: (context, psnap) {
          final products = psnap.data ?? const <Product>[];

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (v) =>
                            setState(() => _query = v.trim().toLowerCase()),
                        decoration: InputDecoration(
                          hintText: 'Cari produk...',
                          prefixIcon: const Icon(Icons.search),
                          filled: false,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide(color: cs.outline),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide(color: cs.outline),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide:
                                BorderSide(color: cs.onSurface, width: 1.5),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Filter harga',
                      onPressed: _openFilter,
                      icon: Badge(
                        isLabelVisible: _priceActive,
                        smallSize: 8,
                        child: const Icon(Icons.filter_alt_outlined),
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Urutkan',
                      icon: const Icon(Icons.sort),
                      initialValue: _sort,
                      onSelected: (v) => setState(() => _sort = v),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'az', child: Text('Nama A-Z')),
                        PopupMenuItem(
                            value: 'low', child: Text('Harga terendah')),
                        PopupMenuItem(
                            value: 'high', child: Text('Harga tertinggi')),
                      ],
                    ),
                  ],
                ),
              ),
              StreamBuilder<List<ProductCategory>>(
                stream: _catStream,
                builder: (context, snap) {
                  final all = snap.data ?? [];
                  final tops = all.where((c) => c.isTop).toList();
                  final names = ['Semua', ...tops.map((c) => c.name)];

                  // Kategori yang dipilih sudah dihapus -> kembali ke Semua.
                  if (snap.hasData && !names.contains(_category)) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() {
                          _category = 'Semua';
                          _sub = '';
                          _brand = '';
                          _preview = '';
                          _menuOpen = false;
                        });
                      }
                    });
                  }

                  final current = tops.where((c) => c.name == _category);
                  final subs = current.isEmpty
                      ? <ProductCategory>[]
                      : all
                          .where((c) => c.parentId == current.first.id)
                          .toList();

                  final chipParts = <String>[
                    _category,
                    if (_sub.isNotEmpty) _sub,
                    if (_brand.isNotEmpty) _brand,
                  ];

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _categoryTabs(names),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 180),
                        alignment: Alignment.topCenter,
                        child: (_menuOpen && current.isNotEmpty)
                            ? _subMenu(current.first, subs, products)
                            : const SizedBox(width: double.infinity),
                      ),
                      if (_sub.isNotEmpty || _brand.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: InputChip(
                              label: Text(chipParts.join(' • ')),
                              onDeleted: () => setState(() {
                                _sub = '';
                                _brand = '';
                              }),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              Expanded(child: _grid(psnap)),
            ],
          );
        },
      ),
    );
  }
}

class _PriceFilterSheet extends StatefulWidget {
  final int? min;
  final int? max;
  const _PriceFilterSheet({this.min, this.max});

  @override
  State<_PriceFilterSheet> createState() => _PriceFilterSheetState();
}

class _PriceFilterSheetState extends State<_PriceFilterSheet> {
  late final TextEditingController _min =
      TextEditingController(text: widget.min?.toString() ?? '');
  late final TextEditingController _max =
      TextEditingController(text: widget.max?.toString() ?? '');

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  int? _parse(String s) => int.tryParse(s.replaceAll('.', '').trim());

  void _apply() {
    var a = _parse(_min.text);
    var b = _parse(_max.text);
    if (a != null && b != null && a > b) {
      final t = a;
      a = b;
      b = t;
    }
    Navigator.pop(context, <int?>[a, b]);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Filter Harga',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _min,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Harga minimum (Rp)',
                      border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _max,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Harga maksimum (Rp)',
                      border: OutlineInputBorder()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.pop(context, <int?>[null, null]),
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                    onPressed: _apply, child: const Text('Terapkan')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}