import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/review.dart';

class ReviewService {
  ReviewService._();
  static final ReviewService instance = ReviewService._();

  final _col = FirebaseFirestore.instance.collection('reviews');

  /// ID dokumen = satu ulasan per (pesanan, produk).
  String idFor(String orderId, String productId) => '${orderId}_$productId';

  Stream<List<Review>> streamForProduct(String productId) => _col
          .where('productId', isEqualTo: productId)
          .snapshots()
          .map((s) {
        final l = s.docs.map(Review.fromDoc).toList();
        l.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return l;
      });

  Stream<bool> hasReviewed(String orderId, String productId) =>
      _col.doc(idFor(orderId, productId)).snapshots().map((d) => d.exists);

  Future<void> add({
    required String orderId,
    required String productId,
    required int rating,
    required String comment,
  }) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw Exception('Silakan login terlebih dahulu');
    await _col.doc(idFor(orderId, productId)).set({
      'productId': productId,
      'orderId': orderId,
      'buyerId': u.uid,
      'buyerName':
          (u.displayName?.isNotEmpty ?? false) ? u.displayName : 'Pengguna',
      'rating': rating,
      'comment': comment,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}