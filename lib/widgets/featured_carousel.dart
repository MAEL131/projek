import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import '../models/product.dart';
import '../screens/product_detail_page.dart';
import '../utils/format.dart';
import 'product_image.dart';

/// "Produk Unggulan": bergeser otomatis, bisa digeser manual, berputar tanpa ujung.
class FeaturedCarousel extends StatefulWidget {
  final List<Product> products;
  const FeaturedCarousel({super.key, required this.products});

  @override
  State<FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<FeaturedCarousel> {
  static const _autoEvery = Duration(seconds: 3);
  static const _pauseAfterTouch = Duration(seconds: 6);

  PageController? _ctrl;
  Timer? _timer;
  int _visible = 0; // jumlah kartu yang terlihat sekaligus
  DateTime _lastTouch = DateTime.fromMillisecondsSinceEpoch(0);

  int get _n => widget.products.length;

  /// Hanya bergeser/berputar kalau produknya lebih banyak dari yang terlihat.
  bool get _loops => _n > _visible;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_autoEvery, (_) => _tick());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final w = MediaQuery.of(context).size.width;
    final v = w >= 900 ? 4 : (w >= 600 ? 3 : 2);
    if (v != _visible) {
      _visible = v;
      _ctrl?.dispose();
      // mulai di tengah supaya bisa digeser mundur juga
      _ctrl = PageController(viewportFraction: 1 / v, initialPage: _n * 500);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl?.dispose();
    super.dispose();
  }

  void _tick() {
    final c = _ctrl;
    if (!mounted || c == null || !c.hasClients || !_loops) return;
    if (DateTime.now().difference(_lastTouch) < _pauseAfterTouch) return;
    c.nextPage(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
    );
  }

  void _step(int dir) {
    final c = _ctrl;
    if (c == null || !c.hasClients) return;
    _lastTouch = DateTime.now();
    const d = Duration(milliseconds: 400);
    if (dir > 0) {
      c.nextPage(duration: d, curve: Curves.easeInOut);
    } else {
      c.previousPage(duration: d, curve: Curves.easeInOut);
    }
  }

  Widget _card(Product p) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProductDetailPage(product: p)),
        ),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withOpacity(0.5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ProductImage(src: p.imageUrl, fit: BoxFit.cover),
                    if (p.soldOut)
                      Container(
                        color: Colors.black54,
                        alignment: Alignment.center,
                        child: const Text('Stok habis',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatRp(p.price),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _arrow(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      elevation: 3,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 22, color: Colors.black87),
        ),
      ),
    );
  }

  Widget _pager() {
    return ScrollConfiguration(
      // supaya bisa digeser dengan mouse di Chrome
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
        },
      ),
      child: Stack(
        children: [
          NotificationListener<ScrollStartNotification>(
            onNotification: (n) {
              if (n.dragDetails != null) _lastTouch = DateTime.now();
              return false;
            },
            child: PageView.builder(
              controller: _ctrl,
              padEnds: false,
              itemBuilder: (_, i) => _card(widget.products[i % _n]),
            ),
          ),
          Positioned(
            left: 4,
            top: 0,
            bottom: 0,
            child: Center(
                child: _arrow(Icons.chevron_left, () => _step(-1))),
          ),
          Positioned(
            right: 4,
            top: 0,
            bottom: 0,
            child: Center(
                child: _arrow(Icons.chevron_right, () => _step(1))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 16),
        const Text('Produk Unggulan',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            final cardW = c.maxWidth / _visible;
            final h = (cardW - 12) + 76; // foto persegi + area teks
            return SizedBox(
              height: h,
              child: _loops
                  ? _pager()
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _n,
                      itemBuilder: (_, i) =>
                          SizedBox(width: cardW, child: _card(widget.products[i])),
                    ),
            );
          },
        ),
      ],
    );
  }
}