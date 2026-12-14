import 'dart:math';

import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/cart_service.dart';
import '../services/product_service.dart';
import '../utils/format.dart';
import '../widgets/cart_button.dart';
import '../widgets/favorite_button.dart';
import '../widgets/product_image.dart';
import '../widgets/review_section.dart';
import 'checkout_page.dart';

class ProductDetailPage extends StatefulWidget {
  final Product product;
  const ProductDetailPage({super.key, required this.product});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  final _cart = CartService.instance;
  late final Stream<Product?> _stream =
      ProductService().streamById(widget.product.id);
  int _qty = 1;

  int _inCart(String id) {
    final found = _cart.items.where((e) => e.id == id);
    return found.isEmpty ? 0 : found.first.qty;
  }

  CartItem _item(Product p, int qty) => CartItem(
        id: p.id,
        sellerId: p.sellerId,
        title: p.name,
        price: p.price,
        thumbnail: p.imageUrl,
        stock: p.stock,
        qty: qty,
      );

  void _addToCart(Product p, int qty) {
    _cart.add(_item(p, qty));
    setState(() => _qty = 1);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('$qty x ${p.name} masuk keranjang'),
        duration: const Duration(seconds: 1),
      ));
  }

  void _buyNow(Product p, int qty) {
    // Checkout langsung untuk produk ini saja, keranjang tidak ikut berubah.
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutPage(items: [_item(p, qty)]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return StreamBuilder<Product?>(
      stream: _stream,
      initialData: widget.product,
      builder: (context, snap) {
        final p = snap.data;
        if (p == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Produk')),
            body: const Center(child: Text('Produk tidak ditemukan')),
          );
        }

        return ListenableBuilder(
          listenable: _cart,
          builder: (context, _) {
            final available = p.stock - _inCart(p.id);
            final maxQty = max(1, available);
            final qty = _qty.clamp(1, maxQty);

            return Scaffold(
              appBar: AppBar(
                title: const Text('Detail Produk'),
                actions: [
                  FavoriteButton(productId: p.id),
                  const CartButton(),
                ],
              ),
              body: ListView(
                children: [
                  ProductImage(
                    src: p.imageUrl,
                    width: double.infinity,
                    height: 300,
                    fit: BoxFit.cover,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(formatRp(p.price),
                            style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: cs.primary)),
                        const SizedBox(height: 6),
                        Text(p.name,
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: (p.soldOut ? Colors.red : Colors.green)
                                .withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            p.soldOut
                                ? 'Stok habis'
                                : 'Stok tersedia: ${p.stock}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.soldOut ? Colors.red : Colors.green,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text('Deskripsi',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(
                          p.description.isEmpty
                              ? 'Penjual belum menambahkan deskripsi.'
                              : p.description,
                          style: TextStyle(
                              color: cs.onSurfaceVariant, height: 1.4),
                        ),
                        const SizedBox(height: 24),
                        ReviewSection(productId: p.id),
                        if (!p.soldOut) ...[
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              const Text('Jumlah',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700)),
                              const Spacer(),
                              IconButton(
                                onPressed: qty > 1
                                    ? () => setState(() => _qty = qty - 1)
                                    : null,
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text('$qty',
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700)),
                              IconButton(
                                onPressed: qty < maxQty && available > 0
                                    ? () => setState(() => _qty = qty + 1)
                                    : null,
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                            ],
                          ),
                          if (available <= 0)
                            Text('Semua stok sudah ada di keranjangmu.',
                                style: TextStyle(
                                    color: cs.onSurfaceVariant, fontSize: 12)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton.icon(
                            onPressed: (p.soldOut || available <= 0)
                                ? null
                                : () => _addToCart(p, qty),
                            icon: const Icon(Icons.add_shopping_cart),
                            label: const Text('Keranjang'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: FilledButton(
                            onPressed:
                                p.soldOut ? null : () => _buyNow(p, qty),
                            child: Text(
                                p.soldOut ? 'Stok habis' : 'Beli Sekarang'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}