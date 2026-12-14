import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/order_model.dart';

/// Dilempar kalau stok produk tidak cukup / produk sudah dihapus.
class StockException implements Exception {
  final String message;
  StockException(this.message);
  @override
  String toString() => message;
}

/// Semua pesanan disimpan di koleksi tingkat atas: orders/{orderId}
class OrderService {
  OrderService._();
  static final OrderService instance = OrderService._();
  factory OrderService() => instance;

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');
  CollectionReference<Map<String, dynamic>> get _products =>
      _db.collection('products');

  String get _uid {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw Exception('Silakan login terlebih dahulu');
    return u.uid;
  }

  List<OrderModel> _toList(QuerySnapshot<Map<String, dynamic>> s) {
    final l = s.docs.map(OrderModel.fromDoc).toList();
    l.sort((a, b) => b.createdAt.compareTo(a.createdAt)); // terbaru di atas
    return l;
  }

  /// CREATE - simpan pesanan + kurangi stok dalam SATU transaksi.
  Future<String> createOrder(OrderModel order) async {
    final orderRef = _orders.doc();

    final need = <String, int>{};
    final names = <String, String>{};
    for (final it in order.items) {
      if (it.productId.isEmpty) continue;
      need[it.productId] = (need[it.productId] ?? 0) + it.qty;
      names[it.productId] = it.title;
    }

    await _db.runTransaction((tx) async {
      final stocks = <String, int>{};
      for (final id in need.keys) {
        final snap = await tx.get(_products.doc(id));
        if (!snap.exists) {
          throw StockException('Produk "${names[id]}" sudah tidak tersedia');
        }
        stocks[id] = (snap.data()?['stock'] as num?)?.toInt() ?? 10;
      }

      for (final e in need.entries) {
        final have = stocks[e.key]!;
        if (have < e.value) {
          throw StockException(have <= 0
              ? 'Stok "${names[e.key]}" habis'
              : 'Stok "${names[e.key]}" tinggal $have');
        }
      }

      for (final e in need.entries) {
        tx.update(_products.doc(e.key), {'stock': stocks[e.key]! - e.value});
      }
      tx.set(orderRef, order.toMap());
    });

    return orderRef.id;
  }

  /// READ (pembeli) - pesanan yang saya beli
  Stream<List<OrderModel>> streamOrders() =>
      _orders.where('buyerId', isEqualTo: _uid).snapshots().map(_toList);

  /// READ (penjual) - pesanan masuk untuk produk saya
  Stream<List<OrderModel>> streamIncoming() =>
      _orders.where('sellerIds', arrayContains: _uid).snapshots().map(_toList);

  /// UPDATE - ubah status biasa (mis. Selesai)
  Future<void> updateStatus(String id, String status) =>
      _orders.doc(id).update({'status': status});

  /// UPDATE (penjual) - kirim pesanan + isi nomor resi
  Future<void> shipOrder(String id, String trackingNumber) =>
      _orders.doc(id).update({
        'status': 'Dikirim',
        'trackingNumber': trackingNumber,
      });

  /// UPDATE - tandai pesanan sudah dibayar
  Future<void> markPaid(String id, String provider) =>
      _orders.doc(id).update({
        'paymentStatus': OrderModel.payPaid,
        'paymentProvider': provider,
        'paidAt': FieldValue.serverTimestamp(),
      });

  /// UPDATE - batalkan pesanan dan kembalikan stok (sekali saja).
  Future<void> cancelOrder(OrderModel order) async {
    final ref = _orders.doc(order.id);

    final back = <String, int>{};
    for (final it in order.items) {
      if (it.productId.isEmpty) continue;
      back[it.productId] = (back[it.productId] ?? 0) + it.qty;
    }

    await _db.runTransaction((tx) async {
      final orderSnap = await tx.get(ref);
      if (!orderSnap.exists) return;
      if (orderSnap.data()?['status'] == 'Dibatalkan') return;

      final stocks = <String, int>{};
      for (final id in back.keys) {
        final s = await tx.get(_products.doc(id));
        if (s.exists) {
          stocks[id] = (s.data()?['stock'] as num?)?.toInt() ?? 10;
        }
      }

      for (final e in stocks.entries) {
        tx.update(_products.doc(e.key), {'stock': e.value + back[e.key]!});
      }
      tx.update(ref, {'status': 'Dibatalkan'});
    });
  }

  /// DELETE
  Future<void> deleteOrder(String id) => _orders.doc(id).delete();
}