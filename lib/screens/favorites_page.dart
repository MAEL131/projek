import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/favorite_service.dart';
import '../services/product_service.dart';
import '../widgets/product_card.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final fav = FavoriteService.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Favorit')),
      body: ListenableBuilder(
        listenable: fav,
        builder: (context, _) => StreamBuilder<List<Product>>(
          stream: ProductService().streamAll(),
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(child: Text('Error: ${snap.error}'));
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = snap.data!.where((p) => fav.isFav(p.id)).toList();
            if (list.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.favorite_border,
                        size: 72,
                        color: Theme.of(context).colorScheme.outline),
                    const SizedBox(height: 12),
                    const Text('Belum ada produk favorit',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                    const Text('Ketuk ikon hati di produk untuk menyimpan'),
                  ],
                ),
              );
            }
            return GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.74,
              ),
              itemCount: list.length,
              // Favorit hanya untuk melihat: tanpa tombol Keranjang.
              itemBuilder: (_, i) =>
                  ProductCard(product: list[i], showCart: false),
            );
          },
        ),
      ),
    );
  }
}