import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Favorit disimpan di users/{uid}/favorites/{productId}.
/// Satu listener dipakai bersama oleh semua ikon hati.
class FavoriteService extends ChangeNotifier {
  FavoriteService._() {
    _init();
  }
  static final FavoriteService instance = FavoriteService._();

  Set<String> _ids = {};
  StreamSubscription? _sub;

  Set<String> get ids => _ids;
  bool isFav(String productId) => _ids.contains(productId);

  CollectionReference<Map<String, dynamic>>? get _col {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('favorites');
  }

  void _init() {
    FirebaseAuth.instance.authStateChanges().listen((_) {
      _sub?.cancel();
      _ids = {};
      notifyListeners();
      final c = _col;
      if (c == null) return;
      _sub = c.snapshots().listen((s) {
        _ids = s.docs.map((d) => d.id).toSet();
        notifyListeners();
      }, onError: (_) {});
    });
  }

  Future<void> toggle(String productId) async {
    final c = _col;
    if (c == null) return;
    if (_ids.contains(productId)) {
      _ids = {..._ids}..remove(productId);
      notifyListeners();
      await c.doc(productId).delete();
    } else {
      _ids = {..._ids, productId};
      notifyListeners();
      await c.doc(productId).set({'addedAt': FieldValue.serverTimestamp()});
    }
  }
}