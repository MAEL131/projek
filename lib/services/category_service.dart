import 'package:cloud_firestore/cloud_firestore.dart';

class ProductCategory {
  final String id;
  final String name;
  final String parentId; // kosong = kategori utama
  final int order;

  const ProductCategory({
    required this.id,
    required this.name,
    this.parentId = '',
    this.order = 0,
  });

  bool get isTop => parentId.isEmpty;
}

class CategoryService {
  CategoryService._();
  static final CategoryService instance = CategoryService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('categories');

  // Isi awal (contoh). Semuanya bisa diedit dan dihapus dari aplikasi.
  static const _defaults = <String, List<String>>{
    'Wanita': ['Pakaian', 'Sepatu', 'Tas'],
    'Pria': ['Pakaian', 'Sepatu', 'Tas'],
    'Anak': ['Pakaian', 'Sepatu', 'Mainan'],
    'Aksesoris': ['Jam Tangan', 'Perhiasan', 'Topi'],
    'Beauty': ['Perawatan Wajah', 'Make Up', 'Parfum'],
  };

  static String _slug(String s) => s.toLowerCase().replaceAll(' ', '-');

  Stream<List<ProductCategory>> stream() => _col.snapshots().map((s) {
        final l = s.docs
            .map((d) {
              final m = d.data();
              return ProductCategory(
                id: d.id,
                name: m['name'] ?? '',
                parentId: m['parentId'] ?? '',
                order: (m['order'] as num?)?.toInt() ?? 0,
              );
            })
            .where((c) => c.name.isNotEmpty)
            .toList();
        l.sort((a, b) {
          final o = a.order.compareTo(b.order);
          return o != 0
              ? o
              : a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
        return l;
      });

  /// Mengisi kategori awal kalau koleksi masih kosong (id tetap, jadi aman dipanggil berulang).
  Future<void> seedIfEmpty() async {
    final s = await _col.limit(1).get();
    if (s.docs.isNotEmpty) return;
    final b = _db.batch();
    var i = 0;
    _defaults.forEach((top, subs) {
      final topId = _slug(top);
      b.set(_col.doc(topId), {'name': top, 'parentId': '', 'order': i++});
      for (var j = 0; j < subs.length; j++) {
        b.set(_col.doc('$topId-${_slug(subs[j])}'),
            {'name': subs[j], 'parentId': topId, 'order': j});
      }
    });
    await b.commit();
  }

  Future<void> add(String name, {String parentId = ''}) => _col.add({
        'name': name.trim(),
        'parentId': parentId,
        'order': DateTime.now().millisecondsSinceEpoch,
      });

  /// Ganti nama + perbarui produk yang memakai nama lama.
  /// Untuk sub-kategori, isi [parentName] dengan nama kategori induknya.
  Future<void> rename(ProductCategory c, String newName,
      {String parentName = ''}) async {
    final name = newName.trim();
    final prods = _db.collection('products');
    final Query<Map<String, dynamic>> q = c.isTop
        ? prods.where('category', isEqualTo: c.name)
        : prods
            .where('category', isEqualTo: parentName)
            .where('subcategory', isEqualTo: c.name);
    final snap = await q.get();

    final b = _db.batch();
    b.update(_col.doc(c.id), {'name': name});
    for (final d in snap.docs) {
      b.update(d.reference,
          c.isTop ? {'category': name} : {'subcategory': name});
    }
    await b.commit();
  }

  /// Hapus kategori (kategori utama ikut menghapus sub-kategorinya).
  Future<void> delete(ProductCategory c) async {
    final b = _db.batch();
    b.delete(_col.doc(c.id));
    if (c.isTop) {
      final kids = await _col.where('parentId', isEqualTo: c.id).get();
      for (final d in kids.docs) {
        b.delete(d.reference);
      }
    }
    await b.commit();
  }
}