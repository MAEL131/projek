import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/order_model.dart';
import '../services/order_service.dart';
import '../utils/format.dart';
import 'orders_page.dart';

class SellerOrdersPage extends StatefulWidget {
  const SellerOrdersPage({super.key});

  @override
  State<SellerOrdersPage> createState() => _SellerOrdersPageState();
}

class _SellerOrdersPageState extends State<SellerOrdersPage> {
  static const _tabs = ['Perlu Dikirim', 'Dikirim', 'Selesai', 'Dibatalkan', 'Semua'];
  String _tab = _tabs.first;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  bool _match(OrderModel o) {
    switch (_tab) {
      case 'Perlu Dikirim':
        return o.status == 'Diproses';
      case 'Dikirim':
        return o.status == 'Dikirim';
      case 'Selesai':
        return o.status == 'Selesai';
      case 'Dibatalkan':
        return o.status == 'Dibatalkan';
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan Masuk')),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.all(8),
              scrollDirection: Axis.horizontal,
              itemCount: _tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text(_tabs[i]),
                selected: _tab == _tabs[i],
                onSelected: (_) => setState(() => _tab = _tabs[i]),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<OrderModel>>(
              stream: OrderService.instance.streamIncoming(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('Gagal memuat pesanan.\n${snap.error}',
                          textAlign: TextAlign.center),
                    ),
                  );
                }
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final list = (snap.data ?? []).where(_match).toList();
                if (list.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inbox_outlined,
                            size: 72,
                            color: Theme.of(context).colorScheme.outline),
                        const SizedBox(height: 12),
                        const Text('Belum ada pesanan di sini',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _card(list[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(OrderModel o) {
    final cs = Theme.of(context).colorScheme;
    final color = OrdersPage.statusColor(o.status);
    final mine = o.itemsFor(_uid);
    final mineTotal = mine.fold<int>(0, (s, i) => s + i.subtotal);
    final shortId = o.id.length < 8 ? o.id : o.id.substring(0, 8);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => _SellerDetail(order: o, sellerId: _uid),
      ),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withOpacity(0.5),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('#${shortId.toUpperCase()}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(o.status,
                      style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
                '${o.buyerName.isEmpty ? o.recipient : o.buyerName} • ${OrdersPage.fmtDate(o.createdAt)}',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
            if (o.needsPayment)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Menunggu pembayaran pembeli',
                    style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ),
            const Divider(height: 22),
            Text(mine.isEmpty ? '-' : mine.first.title,
                maxLines: 1, overflow: TextOverflow.ellipsis),
            if (mine.length > 1)
              Text('+${mine.length - 1} produk lainnya',
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${mine.fold<int>(0, (s, i) => s + i.qty)} barang',
                    style: TextStyle(color: cs.onSurfaceVariant)),
                Text(formatRp(mineTotal),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SellerDetail extends StatefulWidget {
  final OrderModel order;
  final String sellerId;
  const _SellerDetail({required this.order, required this.sellerId});

  @override
  State<_SellerDetail> createState() => _SellerDetailState();
}

class _SellerDetailState extends State<_SellerDetail> {
  final _resi = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _resi.dispose();
    super.dispose();
  }

  Future<void> _ship() async {
    final resi = _resi.text.trim();
    if (resi.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Isi nomor resi (minimal 4 karakter)')));
      return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await OrderService.instance.shipOrder(widget.order.id, resi);
      nav.pop();
      messenger.showSnackBar(
          const SnackBar(content: Text('Pesanan ditandai Dikirim')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal: $e')));
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _info(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(text.isEmpty ? '-' : text)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final cs = Theme.of(context).colorScheme;
    final mine = o.itemsFor(widget.sellerId);
    final mineTotal = mine.fold<int>(0, (s, i) => s + i.subtotal);
    final color = OrdersPage.statusColor(o.status);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Detail Pesanan Masuk',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              Text(o.status,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 4),
          Text(OrdersPage.fmtDate(o.createdAt),
              style: TextStyle(color: cs.onSurfaceVariant)),
          const SizedBox(height: 16),
          for (final i in mine)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text('${i.qty} x ${i.title}')),
                  Text(formatRp(i.subtotal),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total produkmu',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              Text(formatRp(mineTotal),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const Divider(height: 24),
          _info(Icons.person_outline, o.recipient),
          _info(Icons.phone_outlined, o.phone),
          _info(Icons.location_on_outlined, o.address),
          _info(Icons.payments_outlined,
              '${o.paymentMethod} • ${o.paymentStatus}'),
          if (o.note.isNotEmpty) _info(Icons.edit_note_outlined, o.note),
          if (o.trackingNumber.isNotEmpty)
            _info(Icons.local_shipping_outlined, 'Resi: ${o.trackingNumber}'),
          const SizedBox(height: 16),
          if (o.status == 'Diproses')
            o.needsPayment
                ? Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                        'Menunggu pembayaran dari pembeli. Pesanan bisa dikirim setelah dibayar.'),
                  )
                : Column(
                    children: [
                      TextField(
                        controller: _resi,
                        decoration: const InputDecoration(
                          labelText: 'Nomor resi pengiriman',
                          prefixIcon: Icon(Icons.local_shipping_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: _saving ? null : _ship,
                          icon: const Icon(Icons.send_outlined),
                          label: const Text('Kirim Pesanan'),
                        ),
                      ),
                    ],
                  ),
        ],
      ),
    );
  }
}