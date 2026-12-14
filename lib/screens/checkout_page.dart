import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/address.dart';
import '../models/order_model.dart';
import '../services/address_service.dart';
import '../services/cart_service.dart';
import '../services/order_service.dart';
import '../utils/format.dart';
import '../widgets/product_image.dart';
import 'addresses_page.dart';
import 'orders_page.dart';
import 'payment_page.dart';

class CheckoutPage extends StatefulWidget {
  final List<CartItem> items;

  /// Dipanggil setelah pesanan tersimpan (dipakai untuk mengosongkan keranjang).
  final VoidCallback? onSuccess;

  const CheckoutPage({super.key, required this.items, this.onSuccess});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const int _shipping = 15000;
  static const _payments = ['COD (Bayar di Tempat)', 'Transfer Bank', 'E-Wallet'];

  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _phoneC = TextEditingController();
  final _addressC = TextEditingController();
  final _noteC = TextEditingController();

  String _payment = _payments.first;
  bool _loading = false;

  int get _subtotal => widget.items.fold(0, (s, i) => s + i.subtotal);
  int get _total => _subtotal + _shipping;

  @override
  void initState() {
    super.initState();
    _nameC.text = FirebaseAuth.instance.currentUser?.displayName ?? '';

    // Alamat utama terisi otomatis kalau ada.
    AddressService.instance.getDefault().then((a) {
      if (a != null && mounted && _addressC.text.isEmpty) {
        setState(() {
          _nameC.text = a.recipient;
          _phoneC.text = a.phone;
          _addressC.text = a.address;
        });
      }
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _nameC.dispose();
    _phoneC.dispose();
    _addressC.dispose();
    _noteC.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _pickAddress() async {
    final a = await Navigator.push<Address>(
      context,
      MaterialPageRoute(builder: (_) => const AddressesPage(pickMode: true)),
    );
    if (a == null) return;
    setState(() {
      _nameC.text = a.recipient;
      _phoneC.text = a.phone;
      _addressC.text = a.address;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.items.isEmpty) {
      _snack('Keranjang kosong');
      return;
    }

    setState(() => _loading = true);
    final nav = Navigator.of(context);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Silakan login terlebih dahulu');

      final isCod = _payment.startsWith('COD');
      final method = _payment;
      final total = _total;

      final order = OrderModel(
        id: '',
        buyerId: user.uid,
        buyerName: _nameC.text.trim(),
        sellerIds: widget.items
            .map((e) => e.sellerId)
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList(),
        items: widget.items.map((e) => e.toOrderItem()).toList(),
        subtotal: _subtotal,
        shipping: _shipping,
        total: total,
        status: 'Diproses',
        recipient: _nameC.text.trim(),
        phone: _phoneC.text.trim(),
        address: _addressC.text.trim(),
        note: _noteC.text.trim(),
        paymentMethod: method,
        paymentStatus: isCod ? OrderModel.payCod : OrderModel.payUnpaid,
        createdAt: DateTime.now(),
      );

      // Menyimpan pesanan + mengurangi stok dalam satu transaksi.
      final orderId = await OrderService.instance.createOrder(order);
      widget.onSuccess?.call();

      if (!mounted) return;
      if (isCod) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            icon: const Icon(Icons.check_circle_rounded,
                color: Colors.green, size: 56),
            title: const Text('Pesanan Berhasil!'),
            content: const Text(
                'Pesananmu sudah dicatat. Siapkan pembayaran saat barang tiba.'),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Lihat Riwayat'),
              ),
            ],
          ),
        );
      }

      nav.popUntil((r) => r.isFirst);
      nav.push(MaterialPageRoute(builder: (_) => const OrdersPage()));
      if (!isCod) {
        nav.push(MaterialPageRoute(
          builder: (_) => PaymentPage(
            orderId: orderId,
            total: total,
            method: method,
            createdAt: DateTime.now(),
          ),
        ));
      }
    } on StockException catch (e) {
      _snack(e.message);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        _snack('Ditolak Firestore (permission-denied). Cek Firestore Rules.');
      } else {
        _snack('Gagal checkout: ${e.message ?? e.code}');
      }
    } catch (e) {
      _snack('Gagal checkout: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _section('Alamat Pengiriman'),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _pickAddress,
                icon: const Icon(Icons.bookmark_outline),
                label: const Text('Pilih alamat tersimpan'),
              ),
            ),
            TextFormField(
              controller: _nameC,
              textCapitalization: TextCapitalization.words,
              decoration: _dec('Nama penerima', Icons.person_outline),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneC,
              keyboardType: TextInputType.phone,
              decoration: _dec('No. HP', Icons.phone_outlined),
              validator: (v) =>
                  (v ?? '').trim().length < 9 ? 'No. HP tidak valid' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressC,
              maxLines: 3,
              decoration: _dec('Alamat lengkap', Icons.location_on_outlined),
              validator: (v) => (v == null || v.trim().length < 8)
                  ? 'Alamat terlalu pendek'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteC,
              decoration: _dec('Catatan (opsional)', Icons.edit_note_outlined),
            ),
            _section('Metode Pembayaran'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _payments
                  .map((p) => ChoiceChip(
                        label: Text(p),
                        selected: _payment == p,
                        onSelected: (_) => setState(() => _payment = p),
                      ))
                  .toList(),
            ),
            _section('Ringkasan Pesanan'),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  for (final i in widget.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: ProductImage(
                                src: i.thumbnail, width: 48, height: 48),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(i.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                                Text('${i.qty} x ${formatRp(i.price)}',
                                    style: TextStyle(
                                        color: cs.onSurfaceVariant,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                          Text(formatRp(i.subtotal),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  const Divider(height: 24),
                  _row('Subtotal', formatRp(_subtotal)),
                  _row('Ongkos kirim', formatRp(_shipping)),
                  const SizedBox(height: 4),
                  _row('Total', formatRp(_total), bold: true),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _loading ? null : _submit,
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text('Buat Pesanan  •  ${formatRp(_total)}'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Text(t,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      );

  Widget _row(String l, String r, {bool bold = false}) {
    final s = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      fontSize: bold ? 16 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(l, style: s), Text(r, style: s)],
      ),
    );
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      );
}