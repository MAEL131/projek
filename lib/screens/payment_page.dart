import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/order_service.dart';
import '../utils/format.dart';
import 'orders_page.dart';

class PaymentPage extends StatefulWidget {
  final String orderId;
  final int total;
  final String method; // 'Transfer Bank' atau 'E-Wallet'
  final DateTime createdAt;

  const PaymentPage({
    super.key,
    required this.orderId,
    required this.total,
    required this.method,
    required this.createdAt,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  static const _banks = ['BCA', 'BNI', 'Mandiri', 'BRI'];
  static const _wallets = ['GoPay', 'OVO', 'DANA', 'ShopeePay'];

  late final bool _isBank = widget.method.contains('Bank');
  late String _provider = _isBank ? _banks.first : _wallets.first;

  late final DateTime _deadline =
      widget.createdAt.add(const Duration(hours: 24));
  Duration _remaining = Duration.zero;
  Timer? _timer;
  bool _loading = false;

  bool get _expired => _remaining <= Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final r = _deadline.difference(DateTime.now());
    if (mounted) setState(() => _remaining = r.isNegative ? Duration.zero : r);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  String get _countdown =>
      '${_two(_remaining.inHours)}:${_two(_remaining.inMinutes % 60)}:${_two(_remaining.inSeconds % 60)}';

  /// Kode simulasi: selalu sama untuk pesanan + metode yang sama.
  String get _code {
    final seed = (widget.orderId + _provider).codeUnits.fold<int>(
        7, (h, c) => (h * 31 + c) & 0x7fffffff);
    final r = Random(seed);
    String digits(int n) => List.generate(n, (_) => r.nextInt(10)).join();
    return _isBank ? '8808${digits(11)}' : 'PAY${digits(9)}';
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _pay() async {
    setState(() => _loading = true);
    final nav = Navigator.of(context);
    try {
      await Future.delayed(const Duration(seconds: 1)); // simulasi memproses
      await OrderService.instance.markPaid(widget.orderId, _provider);

      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          icon: const Icon(Icons.check_circle_rounded,
              color: Colors.green, size: 56),
          title: const Text('Pembayaran Berhasil!'),
          content: Text(
              '${formatRp(widget.total)} dibayar via $_provider. Pesananmu sedang diproses.'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Lihat Pesanan'),
            ),
          ],
        ),
      );

      nav.popUntil((r) => r.isFirst);
      nav.push(MaterialPageRoute(builder: (_) => const OrdersPage()));
    } catch (e) {
      _snack('Gagal memproses pembayaran: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final options = _isBank ? _banks : _wallets;
    final steps = _isBank
        ? [
            'Buka aplikasi m-banking $_provider',
            'Pilih menu Transfer → Virtual Account',
            'Masukkan nomor VA dan pastikan nominalnya sesuai',
          ]
        : [
            'Buka aplikasi $_provider',
            'Pilih menu Bayar / Masukkan kode pembayaran',
            'Masukkan kode di bawah dan konfirmasi nominalnya',
          ];

    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Text('Total Pembayaran',
                    style: TextStyle(color: cs.onPrimaryContainer)),
                const SizedBox(height: 4),
                Text(formatRp(widget.total),
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: cs.onPrimaryContainer)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.timer_outlined,
                        size: 18, color: cs.onPrimaryContainer),
                    const SizedBox(width: 6),
                    Text(
                      _expired
                          ? 'Waktu pembayaran habis'
                          : 'Bayar dalam $_countdown',
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: cs.onPrimaryContainer),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(_isBank ? 'Pilih Bank' : 'Pilih E-Wallet',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options
                .map((o) => ChoiceChip(
                      label: Text(o),
                      selected: _provider == o,
                      onSelected: (_) => setState(() => _provider = o),
                    ))
                .toList(),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withOpacity(0.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_isBank ? 'Nomor Virtual Account' : 'Kode Pembayaran',
                          style: TextStyle(
                              color: cs.onSurfaceVariant, fontSize: 12)),
                      const SizedBox(height: 4),
                      SelectableText(_code,
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Salin',
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: _code));
                    _snack('Nomor disalin');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('Cara Pembayaran',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (var i = 0; i < steps.length; i++)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 12,
                backgroundColor: cs.primary,
                child: Text('${i + 1}',
                    style: TextStyle(color: cs.onPrimary, fontSize: 12)),
              ),
              title: Text(steps[i]),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Mode simulasi: tidak ada uang sungguhan yang ditransfer. '
                    'Tekan "Saya Sudah Bayar" untuk menandai pesanan lunas.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: (_loading || _expired) ? null : _pay,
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
                  : const Text('Saya Sudah Bayar'),
            ),
          ),
        ),
      ),
    );
  }
}