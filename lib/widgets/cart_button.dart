import 'package:flutter/material.dart';

import '../screens/cart_page.dart';
import '../services/cart_service.dart';

/// Ikon keranjang dengan badge jumlah barang. Taruh di AppBar actions.
class CartButton extends StatelessWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: CartService.instance,
      builder: (context, _) {
        final n = CartService.instance.totalQty;
        return IconButton(
          tooltip: 'Keranjang',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CartPage()),
          ),
          icon: Badge(
            isLabelVisible: n > 0,
            label: Text('$n'),
            child: const Icon(Icons.shopping_cart_outlined),
          ),
        );
      },
    );
  }
}