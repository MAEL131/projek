import 'package:flutter/material.dart';

import '../models/product.dart';
import '../screens/product_detail_page.dart';
import '../services/cart_service.dart';
import '../utils/format.dart';
import 'favorite_button.dart';
import 'product_image.dart';

class ProductCard extends StatelessWidget {
  final Product product;

  /// true di halaman "Produk Saya": tampilkan menu Edit/Hapus.
  final bool showActions;

  /// true: tampilkan tombol Keranjang. false: kartu hanya untuk dilihat.
  /// null: ikut aturan lama (tampil kalau bukan mode Edit/Hapus).
  final bool? showCart;

  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const ProductCard({
    super.key,
    required this.product,
    this.showActions = false,
    this.showCart,
    this.onEdit,
    this.onDelete,
  });

  bool get _cart => showCart ?? !showActions;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final p = product;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProductDetailPage(product: p)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withOpacity(0.5),
          borderRadius: BorderRadius.circular(18),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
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
                  Positioned(
                    top: 4,
                    right: 4,
                    child: showActions
                        ? CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.black45,
                            child: PopupMenuButton<String>(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.more_vert,
                                  color: Colors.white, size: 20),
                              onSelected: (v) => v == 'edit'
                                  ? onEdit?.call()
                                  : onDelete?.call(),
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                    value: 'edit', child: Text('Edit')),
                                PopupMenuItem(
                                    value: 'delete', child: Text('Hapus')),
                              ],
                            ),
                          )
                        : FavoriteButton(productId: p.id, overlay: true),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(formatRp(p.price),
                      style: TextStyle(
                          color: cs.primary, fontWeight: FontWeight.w800)),
                  Text(
                      p.soldOut
                          ? 'Stok habis'
                          : '${p.category} • Stok: ${p.stock}',
                      style: TextStyle(
                          color: p.soldOut ? Colors.red : cs.onSurfaceVariant,
                          fontSize: 11)),
                  if (!_cart) const SizedBox(height: 6),
                ],
              ),
            ),
            if (_cart)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: p.soldOut
                        ? null
                        : () {
                            CartService.instance.addProduct(p);
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(SnackBar(
                                content: Text('${p.name} masuk keranjang'),
                                duration: const Duration(seconds: 1),
                              ));
                          },
                    icon: const Icon(Icons.add_shopping_cart, size: 18),
                    label: Text(p.soldOut ? 'Habis' : 'Keranjang'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}