import 'package:flutter/material.dart';

import '../models/order_model.dart';
import '../models/product.dart';
import '../services/order_service.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/product_image.dart';
import '../widgets/review_section.dart';
import 'payment_page.dart';

class OrdersPage extends StatefulWidget {
  /// 0 Semua, 1 Belum Bayar, 2 Dikemas, 3 Dikirim,
  /// 4 Selesai, 5 Pengembalian, 6 Dibatalkan
  final int initialTab;
  const OrdersPage({super.key, this.initialTab = 0});

  static const tabs = [
    'Semua',
    'Belum Bayar',
    'Dikemas',
    'Dikirim',
    'Selesai',
    'Pengembalian',
    'Dibatalkan',
  ];

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];

  static String fmtDate(DateTime d) {
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '${d.day} ${_months[d.month - 1]} ${d.year}, $h:$m';
  }

  static Color statusColor(String s) {
    switch (s) {
      case 'Dikirim':
        return Colors.blue;
      case 'Selesai':
        return Colors.green;
      case 'Dibatalkan':
        return Colors.red;
      case 'Pengembalian':
        return const Color(0xFF9C4A72);
      default:
        return Colors.orange;
    }
  }

  /// Apakah pesanan [o] masuk ke tab nomor [tab].
  static bool matches(int tab, OrderModel o) {
    switch (tab) {
      case 1:
        return o.needsPayment;
      case 2:
        return o.status == 'Diproses' && !o.needsPayment;
      case 3:
        return o.status == 'Dikirim';
      case 4:
        return o.status == 'Selesai';
      case 5:
        return o.status == 'Pengembalian';
      case 6:
        return o.status == 'Dibatalkan';
      default:
        return true;
    }
  }

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late final Stream<List<OrderModel>> _stream =
      OrderService.instance.streamOrders();

  @override
  Widget build(BuildContext context) {
    final tabs = OrdersPage.tabs;

    return DefaultTabController(
      length: tabs.length,
      initialIndex: widget.initialTab.clamp(0, tabs.length - 1),
      child: StreamBuilder<List<OrderModel>>(
        stream: _stream,
        builder: (context, snap) {
          final all = snap.data ?? const <OrderModel>[];

          int count(int tab) => all.where((o) => OrdersPage.matches(tab, o)).length;

          String label(int i) {
            // jumlah ditampilkan untuk tab yang butuh perhatian
            if (i >= 1 && i <= 3 && count(i) > 0) {
              return '${tabs[i]} (${count(i)})';
            }
            return tabs[i];
          }

          Widget body;
          if (snap.hasError) {
            body = Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Gagal memuat riwayat.\n${snap.error}',
                    textAlign: TextAlign.center),
              ),
            );
          } else if (snap.connectionState == ConnectionState.waiting &&
              !snap.hasData) {
            body = const Center(child: CircularProgressIndicator());
          } else {
            body = Column(
              children: [
                Container(
                  color: Colors.white,
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: AppTheme.maroon,
                    unselectedLabelColor: Colors.black54,
                    indicatorColor: AppTheme.maroon,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                    tabs: [
                      for (var i = 0; i < tabs.length; i++) Tab(text: label(i)),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      for (var i = 0; i < tabs.length; i++)
                        _OrderList(
                          orders: all
                              .where((o) => OrdersPage.matches(i, o))
                              .toList(),
                          tabName: tabs[i],
                        ),
                    ],
                  ),
                ),
              ],
            );
          }

          return Scaffold(
            appBar: AppBar(title: const Text('Riwayat Pesanan')),
            body: body,
          );
        },
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  final List<OrderModel> orders;
  final String tabName;
  const _OrderList({required this.orders, required this.tabName});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 72, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              tabName == 'Semua'
                  ? 'Belum ada pesanan'
                  : 'Tidak ada pesanan "$tabName"',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _OrderCard(order: orders[i]),
    );
  }
}

/// Foto item pesanan: pakai thumbnail kalau ada (URL), kalau tidak ambil dari produknya.
class _OrderThumb extends StatefulWidget {
  final OrderItem item;
  final double size;
  const _OrderThumb({required this.item, required this.size});

  @override
  State<_OrderThumb> createState() => _OrderThumbState();
}

class _OrderThumbState extends State<_OrderThumb> {
  Future<Product?>? _future;

  @override
  void initState() {
    super.initState();
    if (widget.item.thumbnail.isEmpty && widget.item.productId.isNotEmpty) {
      _future = ProductService().getById(widget.item.productId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    Widget child;
    if (widget.item.thumbnail.isNotEmpty) {
      child = ProductImage(src: widget.item.thumbnail, width: s, height: s);
    } else if (_future == null) {
      child = ProductImage(src: '', width: s, height: s);
    } else {
      child = FutureBuilder<Product?>(
        future: _future,
        builder: (_, snap) =>
            ProductImage(src: snap.data?.imageUrl ?? '', width: s, height: s),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(width: s, height: s, child: child),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = OrdersPage.statusColor(order.status);
    final first = order.items.isNotEmpty ? order.items.first : null;
    final shortId = order.id.length < 8 ? order.id : order.id.substring(0, 8);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => _DetailSheet(order: order),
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
                  child: Text(order.status,
                      style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(OrdersPage.fmtDate(order.createdAt),
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
            if (order.needsPayment)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Belum dibayar',
                    style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ),
            const Divider(height: 22),
            Row(
              children: [
                if (first != null) _OrderThumb(item: first, size: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(first?.title ?? '-',
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (order.items.length > 1)
                        Text('+${order.items.length - 1} produk lainnya',
                            style: TextStyle(
                                color: cs.onSurfaceVariant, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${order.totalQty} barang',
                    style: TextStyle(color: cs.onSurfaceVariant)),
                Text(formatRp(order.total),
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

class _DetailSheet extends StatelessWidget {
  final OrderModel order;
  const _DetailSheet({required this.order});

  @override
  Widget build(BuildContext context) {
    final o = order;
    final cs = Theme.of(context).colorScheme;
    final color = OrdersPage.statusColor(o.status);
    final done = o.status == 'Selesai' || o.status == 'Dibatalkan';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Detail Pesanan',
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
          for (final i in o.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  _OrderThumb(item: i, size: 44),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('${i.qty} x ${i.title}',
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: 8),
                  Text(formatRp(i.subtotal),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          if (o.status == 'Selesai') ...[
            const Divider(height: 28),
            const Text('Ulasan Produk',
                style: TextStyle(fontWeight: FontWeight.w700)),
            for (final i in o.items)
              Row(
                children: [
                  Expanded(
                    child: Text(i.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  ReviewButton(order: o, item: i),
                ],
              ),
          ],
          const Divider(height: 28),
          _line('Subtotal', formatRp(o.subtotal)),
          _line('Ongkos kirim', formatRp(o.shipping)),
          _line('Total', formatRp(o.total), bold: true),
          const Divider(height: 28),
          _info(Icons.person_outline, o.recipient),
          _info(Icons.phone_outlined, o.phone),
          _info(Icons.location_on_outlined, o.address),
          _info(Icons.payments_outlined, o.paymentMethod),
          _info(
            Icons.verified_outlined,
            o.paymentProvider.isEmpty
                ? o.paymentStatus
                : '${o.paymentStatus} via ${o.paymentProvider}',
          ),
          if (o.note.isNotEmpty) _info(Icons.edit_note_outlined, o.note),
          if (o.trackingNumber.isNotEmpty)
            _info(Icons.local_shipping_outlined, 'Resi: ${o.trackingNumber}'),
          const SizedBox(height: 20),
          if (o.needsPayment)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.payment),
                  label: Text('Bayar Sekarang • ${formatRp(o.total)}'),
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PaymentPage(
                          orderId: o.id,
                          total: o.total,
                          method: o.paymentMethod,
                          createdAt: o.createdAt,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          if (o.status == 'Diproses' || o.status == 'Dikirim')
            Row(
              children: [
                // Batalkan hanya sebelum dikirim penjual (stok dikembalikan).
                if (o.status == 'Diproses')
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _run(
                        context,
                        () => OrderService.instance.cancelOrder(o),
                        'Pesanan dibatalkan',
                      ),
                      child: const Text('Batalkan'),
                    ),
                  ),
                // "Pesanan Diterima" hanya setelah penjual mengirim.
                if (o.status == 'Dikirim')
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _run(
                        context,
                        () => OrderService.instance
                            .updateStatus(o.id, 'Selesai'),
                        'Pesanan ditandai selesai',
                      ),
                      child: const Text('Pesanan Diterima'),
                    ),
                  ),
              ],
            ),
          if (o.status == 'Selesai') ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.assignment_return_outlined),
                label: const Text('Ajukan Pengembalian'),
                onPressed: () => _confirmReturn(context),
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (o.status == 'Pengembalian')
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: OrdersPage.statusColor('Pengembalian').withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                  'Pengajuan pengembalian sudah dikirim dan sedang menunggu penjual.'),
            ),
          if (done)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus dari Riwayat'),
                onPressed: () => _confirmDelete(context),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _run(BuildContext context, Future<void> Function() action,
      String okMsg) async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await action();
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(okMsg)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  Future<void> _confirmReturn(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ajukan pengembalian?'),
        content: const Text(
            'Pesanan ini akan dipindahkan ke tab Pengembalian dan menunggu penjual.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ajukan')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await _run(
        context,
        () => OrderService.instance.updateStatus(order.id, 'Pengembalian'),
        'Pengajuan pengembalian dikirim',
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus pesanan?'),
        content: const Text('Pesanan ini akan dihapus permanen dari riwayat.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await _run(context, () => OrderService.instance.deleteOrder(order.id),
          'Pesanan dihapus');
    }
  }

  Widget _line(String l, String r, {bool bold = false}) {
    final s = TextStyle(
        fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
        fontSize: bold ? 16 : 14);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(l, style: s), Text(r, style: s)],
      ),
    );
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
}