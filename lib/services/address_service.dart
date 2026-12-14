import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/address.dart';

/// Alamat disimpan di users/{uid}/addresses/{id}.
class AddressService {
  AddressService._();
  static final AddressService instance = AddressService._();

  CollectionReference<Map<String, dynamic>> get _col {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw Exception('Silakan login terlebih dahulu');
    return FirebaseFirestore.instance
        .collection('users')
        .doc(u.uid)
        .collection('addresses');
  }

  Stream<List<Address>> stream() => _col.snapshots().map((s) {
        final l = s.docs.map((d) => Address.fromMap(d.id, d.data())).toList();
        l.sort((a, b) {
          if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
          return a.label.toLowerCase().compareTo(b.label.toLowerCase());
        });
        return l;
      });

  Future<Address?> getDefault() async {
    final s = await _col.where('isDefault', isEqualTo: true).limit(1).get();
    if (s.docs.isEmpty) return null;
    return Address.fromMap(s.docs.first.id, s.docs.first.data());
  }

  /// Tambah (id kosong) atau ubah. Kalau isDefault, alamat lain jadi bukan utama.
  Future<void> save(Address a) async {
    final c = _col;
    final ref = a.id.isEmpty ? c.doc() : c.doc(a.id);
    final batch = FirebaseFirestore.instance.batch();
    if (a.isDefault) {
      final others = await c.where('isDefault', isEqualTo: true).get();
      for (final d in others.docs) {
        if (d.id != ref.id) batch.update(d.reference, {'isDefault': false});
      }
    }
    batch.set(ref, a.toMap());
    await batch.commit();
  }

  Future<void> setDefault(String id) async {
    final c = _col;
    final batch = FirebaseFirestore.instance.batch();
    final others = await c.where('isDefault', isEqualTo: true).get();
    for (final d in others.docs) {
      if (d.id != id) batch.update(d.reference, {'isDefault': false});
    }
    batch.update(c.doc(id), {'isDefault': true});
    await batch.commit();
  }

  Future<void> delete(String id) => _col.doc(id).delete();
}