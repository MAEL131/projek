import 'package:flutter/material.dart';

import '../services/favorite_service.dart';

class FavoriteButton extends StatelessWidget {
  final String productId;

  /// true: tampil sebagai bulatan gelap di atas foto (dipakai di kartu produk).
  final bool overlay;

  const FavoriteButton({
    super.key,
    required this.productId,
    this.overlay = false,
  });

  @override
  Widget build(BuildContext context) {
    final fav = FavoriteService.instance;
    return ListenableBuilder(
      listenable: fav,
      builder: (context, _) {
        final on = fav.isFav(productId);
        final icon = Icon(
          on ? Icons.favorite : Icons.favorite_border,
          color: on ? Colors.red : (overlay ? Colors.white : null),
        );
        if (overlay) {
          return CircleAvatar(
            radius: 16,
            backgroundColor: Colors.black45,
            child: IconButton(
              padding: EdgeInsets.zero,
              iconSize: 18,
              onPressed: () => fav.toggle(productId),
              icon: icon,
            ),
          );
        }
        return IconButton(
          tooltip: 'Favorit',
          onPressed: () => fav.toggle(productId),
          icon: icon,
        );
      },
    );
  }
}