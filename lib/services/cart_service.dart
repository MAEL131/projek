import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/order_model.dart';
import '../models/product.dart';

class CartItem {
  final String id;
  final String sellerId;
  final String title;
  final int price;
  final String thumbnail; // URL atau data:image base64
  int stock; // batas jumlah yang boleh dibeli
  int qty;

  CartItem({
    required this.id,
    required this.title,
    required this.price,
    this.sellerId = '',
    this.thumbnail = '',
    this.stock = 999999,
    this.qty = 1,
  });

  int get subtotal => price * qty;

  /// Foto base64 tidak ikut disimpan ke pesanan (dokumen Firestore dibatasi 1 MB).
  /// Riwayat pesanan mengambil foto dari produknya lewat productId.
  OrderItem toOrderItem() => OrderItem(
        productId: id,
        sellerId: sellerId,
        title: title,
        price: price,
        qty: qty,
        thumbnail: thumbnail.startsWith('data:') ? '' : thumbnail,
      );
}

class CartService extends ChangeNotifier {
  CartService._();
  static final CartService instance = CartService._();
  factory CartService() => instance;

  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get totalQty => _items.fold(0, (s, i) => s + i.qty);
  int get subtotal => _items.fold(0, (s, i) => s + i.subtotal);

  void add(CartItem item) {
    if (item.stock <= 0) return; // stok habis, tidak bisa masuk keranjang

    final i = _items.indexWhere((e) => e.id == item.id);
    if (i >= 0) {
      final it = _items[i];
      it.stock = item.stock; // pakai info stok terbaru
      it.qty = min(it.stock, it.qty + item.qty);
    } else {
      item.qty = min(item.stock, item.qty);
      _items.add(item);
    }
    notifyListeners();
  }

  void addProduct(Product p) => add(CartItem(
        id: p.id,
        sellerId: p.sellerId,
        title: p.name,
        price: p.price,
        thumbnail: p.imageUrl,
        stock: p.stock,
      ));

  void increment(String id) {
    final i = _items.indexWhere((e) => e.id == id);
    if (i < 0) return;
    if (_items[i].qty >= _items[i].stock) return; // sudah mentok stok
    _items[i].qty++;
    notifyListeners();
  }

  void decrement(String id) {
    final i = _items.indexWhere((e) => e.id == id);
    if (i < 0) return;
    if (_items[i].qty > 1) {
      _items[i].qty--;
    } else {
      _items.removeAt(i);
    }
    notifyListeners();
  }

  void remove(String id) {
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}