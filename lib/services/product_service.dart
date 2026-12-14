import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/product.dart';

class ProductService {
  final _col = FirebaseFirestore.instance.collection('products');

  List<Product> _sorted(QuerySnapshot<Map<String, dynamic>> s) {
    final list = s.docs.map(Product.fromDoc).toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  String get currentUid => FirebaseAuth.instance.currentUser?.uid ?? '';

  // READ - semua produk (untuk Beranda)
  Stream<List<Product>> streamAll() => _col.snapshots().map(_sorted);

  // READ - produk milik user yang login (untuk tab Produk)
  Stream<List<Product>> streamMine() {
    final uid = currentUid;
    if (uid.isEmpty) return Stream.value(<Product>[]);
    return _col.where('sellerId', isEqualTo: uid).snapshots().map(_sorted);
  }

  // READ - satu produk
  Future<Product?> getById(String id) async {
    final doc = await _col.doc(id).get();
    return doc.exists ? Product.fromDoc(doc) : null;
  }
  // READ - satu produk, realtime (supaya stok di halaman detail selalu terbaru)
  Stream<Product?> streamById(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Product.fromDoc(d) : null);
  // CREATE
  Future<void> add(Product p) =>
      _col.add({...p.toMap(), 'createdAt': FieldValue.serverTimestamp()});

  // UPDATE
  Future<void> update(Product p) => _col.doc(p.id).update(p.toMap());

  // DELETE
  Future<void> delete(String id) => _col.doc(id).delete();
}