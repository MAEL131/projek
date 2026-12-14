import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/order_model.dart';
import '../services/cart_service.dart';
import '../services/order_service.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'addresses_page.dart';
import 'cart_page.dart';
import 'edit_profile_page.dart';
import 'favorites_page.dart';
import 'orders_page.dart';

// ---------------------------------------------------------------------------
// Data contoh (belum terhubung ke backend). Ganti kalau fiturnya sudah ada.
// ---------------------------------------------------------------------------
const int _following = 0;
const int _followers = 0;
const int _walletBalance = 661;
const String _voucherCount = '50+ voucher';
const String _memberTier = 'Classic';

/// Palet halaman profil. Warna utama mengikuti AppTheme.maroon.
class _P {
  static Color get maroon => AppTheme.maroon;
  static Color get maroonDark =>
      Color.lerp(AppTheme.maroon, Colors.black, 0.35)!;
  static const mauve = Color(0xFF9C4A72); // aksen: tombol aksi & lencana
  static const maroonSoft = Color(0xFFF8E9EC); // latar banner promo
  static const pageBg = Color(0xFFF3F3F3); // latar luar halaman
  static const gold = Color(0xFFE9B949); // aksen VIP / member
  static const muted = Color(0xFF7A7A7A);
  static const maxWidth = 720.0;
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  void _soon(BuildContext context, String what) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('$what segera hadir'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ));
  }

  void _go(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu login lagi untuk melanjutkan belanja.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _P.mauve),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await FirebaseAuth.instance.signOut();
    CartService.instance.clear();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    }
  }

  void _showHelp(BuildContext context) {
    const faq = [
      [
        'Bagaimana cara membeli produk?',
        'Pilih produk di Beranda, tambahkan ke keranjang atau tekan Beli Sekarang, lalu lanjutkan ke checkout.'
      ],
      [
        'Bagaimana cara membayar?',
        'Pilih COD, Transfer Bank, atau E-Wallet saat checkout. Pembayaran non-COD bisa dilanjutkan dari Riwayat Pesanan.'
      ],
      [
        'Bagaimana cara menjual produk?',
        'Buka tab Produk lalu tekan Jual Produk. Pesanan yang masuk muncul di tab Masuk.'
      ],
      [
        'Bagaimana membatalkan pesanan?',
        'Buka Riwayat Pesanan, pilih pesanan berstatus Diproses, lalu tekan Batalkan. Stok akan dikembalikan.'
      ],
    ];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          const Text('Pusat Bantuan',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final f in faq)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 12),
              title: Text(f[0],
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              expandedAlignment: Alignment.centerLeft,
              children: [Text(f[1], style: const TextStyle(color: _P.muted))],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, snap) {
        final user = snap.data;
        if (user == null) {
          return const Scaffold(backgroundColor: _P.pageBg);
        }
        final name = (user.displayName?.isNotEmpty ?? false)
            ? user.displayName!
            : 'Pengguna';

        return Scaffold(
          backgroundColor: _P.pageBg,
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              _Header(
                name: name,
                email: user.email ?? '-',
                onSettings: () => _go(context, const EditProfilePage()),
                onCart: () => _go(context, const CartPage()),
                onChat: () => _soon(context, 'Fitur chat'),
                onMember: () => _soon(context, 'Program member'),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _P.maxWidth),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
                    child: Column(
                      children: [
                        const _PromoCard(),
                        const SizedBox(height: 12),
                        _OrdersCard(
                          onOpen: (tab) =>
                              _go(context, OrdersPage(initialTab: tab)),
                        ),
                        const SizedBox(height: 12),
                        _WalletCard(onTap: (w) => _soon(context, w)),
                        const SizedBox(height: 12),
                        _MenuCard(items: [
                          _MenuItem(Icons.edit_outlined, 'Edit Profil',
                              () => _go(context, const EditProfilePage())),
                          _MenuItem(Icons.location_on_outlined, 'Alamat Saya',
                              () => _go(context, const AddressesPage())),
                          _MenuItem(Icons.favorite_border, 'Favorit',
                              () => _go(context, const FavoritesPage())),
                          _MenuItem(Icons.help_outline, 'Pusat Bantuan',
                              () => _showHelp(context)),
                        ]),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            onPressed: () => _confirmLogout(context),
                            style: FilledButton.styleFrom(
                              backgroundColor: _P.mauve,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            child: const Text('Keluar',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ===========================================================================
// HEADER: ikon kanan atas, info pengguna, banner VIP
// ===========================================================================
class _Header extends StatelessWidget {
  final String name;
  final String email;
  final VoidCallback onSettings;
  final VoidCallback onCart;
  final VoidCallback onChat;
  final VoidCallback onMember;

  const _Header({
    required this.name,
    required this.email,
    required this.onSettings,
    required this.onCart,
    required this.onChat,
    required this.onMember,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: _P.maroon,
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _P.maxWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: 'Pengaturan',
                            onPressed: onSettings,
                            icon: const Icon(Icons.settings_outlined,
                                color: Colors.white),
                          ),
                          ListenableBuilder(
                            listenable: CartService.instance,
                            builder: (context, _) {
                              final n = CartService.instance.totalQty;
                              return IconButton(
                                tooltip: 'Keranjang',
                                onPressed: onCart,
                                icon: Badge(
                                  isLabelVisible: n > 0,
                                  label: Text('$n'),
                                  backgroundColor: Colors.white,
                                  textColor: _P.maroon,
                                  child: const Icon(
                                      Icons.shopping_cart_outlined,
                                      color: Colors.white),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            tooltip: 'Pesan',
                            onPressed: onChat,
                            icon: const Icon(Icons.chat_bubble_outline,
                                color: Colors.white),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 32,
                              backgroundColor: const Color(0xFFF4DDE3),
                              child: Text(
                                name[0].toUpperCase(),
                                style: TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w800,
                                    color: _P.maroon),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 2),
                                  Text(email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12)),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 12,
                                    runSpacing: 6,
                                    children: [
                                      InkWell(
                                        onTap: onMember,
                                        borderRadius:
                                            BorderRadius.circular(20),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: _P.mauve,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                                color: Colors.white24),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(_memberTier,
                                                  style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700)),
                                              Icon(Icons.chevron_right,
                                                  size: 16,
                                                  color: Colors.white),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const Text(
                                          '$_following Mengikuti  |  $_followers Pengikut',
                                          style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // Banner VIP tipis
        Container(
          width: double.infinity,
          color: _P.maroonDark,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _P.maxWidth),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.workspace_premium, size: 18, color: _P.gold),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text('Dapatkan extra diskon setiap hari',
                          style: TextStyle(
                              color: _P.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ),
                    Icon(Icons.chevron_right, size: 18, color: _P.gold),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// Kartu dasar (putih bersih)
// ===========================================================================
class _CardBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  const _CardBox({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: child,
    );
  }
}

// ===========================================================================
// KARTU PROMO: hadiah pengguna baru + countdown + 2 voucher
// ===========================================================================
class _PromoCard extends StatelessWidget {
  const _PromoCard();

  @override
  Widget build(BuildContext context) {
    return _CardBox(
      color: _P.maroonSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Hadiah Pengguna Baru',
                    style: TextStyle(
                        color: _P.maroon,
                        fontSize: 15,
                        fontWeight: FontWeight.w800)),
              ),
              const _Countdown(),
            ],
          ),
          const SizedBox(height: 12),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _VoucherCard(
                  big: '100%',
                  label: 'Diskon',
                  desc: 'Untuk pembelian pertama',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _VoucherCard(
                  big: 'Gratis',
                  label: 'Ongkir',
                  desc: 'Maks. Rp15.000',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Hitung mundur sampai tengah malam (reset harian).
class _Countdown extends StatefulWidget {
  const _Countdown();

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Timer? _timer;
  Duration _left = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day + 1);
    if (mounted) setState(() => _left = end.difference(now));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Widget _box(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: _P.maroon,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(t,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13)),
      );

  Widget _sep() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Text(':',
            style: TextStyle(color: _P.maroon, fontWeight: FontWeight.w800)),
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _box(_two(_left.inHours)),
        _sep(),
        _box(_two(_left.inMinutes % 60)),
        _sep(),
        _box(_two(_left.inSeconds % 60)),
      ],
    );
  }
}

class _VoucherCard extends StatefulWidget {
  final String big;
  final String label;
  final String desc;

  const _VoucherCard({
    required this.big,
    required this.label,
    required this.desc,
  });

  @override
  State<_VoucherCard> createState() => _VoucherCardState();
}

class _VoucherCardState extends State<_VoucherCard> {
  bool _claimed = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _P.maroon.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(widget.big,
                  style: TextStyle(
                      color: _P.maroon,
                      fontSize: 22,
                      fontWeight: FontWeight.w900)),
              const SizedBox(width: 6),
              Text(widget.label,
                  style: TextStyle(
                      color: _P.maroon,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 4),
          Text(widget.desc,
              style: const TextStyle(color: _P.muted, fontSize: 11)),
          const SizedBox(height: 8),
          InkWell(
            onTap: _claimed
                ? null
                : () {
                    setState(() => _claimed = true);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                        content: Text(
                            'Voucher ${widget.big} ${widget.label} diklaim'),
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 1),
                      ));
                  },
            child: Text(_claimed ? 'Diklaim ✓' : 'Klaim >',
                style: TextStyle(
                    color: _claimed ? _P.muted : _P.maroon,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// KARTU PESANAN SAYA (jumlah dihitung dari pesanan sungguhan)
// ===========================================================================
class _OrdersCard extends StatefulWidget {
  /// Dipanggil dengan nomor tab: 0 Semua, 1 Belum Bayar, 2 Dikemas,
  /// 3 Dikirim, 4 Selesai.
  final void Function(int tab) onOpen;
  const _OrdersCard({required this.onOpen});

  @override
  State<_OrdersCard> createState() => _OrdersCardState();
}

class _OrdersCardState extends State<_OrdersCard> {
  late final Stream<List<OrderModel>> _stream =
      OrderService.instance.streamOrders();

  @override
  Widget build(BuildContext context) {
    return _CardBox(
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Pesanan Saya',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              ),
              InkWell(
                onTap: () => widget.onOpen(0),
                child: const Text('Lihat Riwayat Pesanan >',
                    style: TextStyle(color: _P.muted, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          StreamBuilder<List<OrderModel>>(
            stream: _stream,
            builder: (context, snap) {
              final list = snap.data ?? const <OrderModel>[];
              final unpaid = list.where((o) => o.needsPayment).length;
              final packing = list
                  .where((o) => o.status == 'Diproses' && !o.needsPayment)
                  .length;
              final shipped = list.where((o) => o.status == 'Dikirim').length;
              final review = list.where((o) => o.status == 'Selesai').length;

              return Row(
                children: [
                  _OrderIcon(Icons.account_balance_wallet_outlined,
                      'Belum Bayar', unpaid, () => widget.onOpen(1)),
                  _OrderIcon(Icons.inventory_2_outlined, 'Dikemas', packing,
                      () => widget.onOpen(2)),
                  _OrderIcon(Icons.local_shipping_outlined, 'Dikirim', shipped,
                      () => widget.onOpen(3)),
                  _OrderIcon(Icons.star_border_rounded, 'Beri Penilaian',
                      review, () => widget.onOpen(4)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _OrderIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  const _OrderIcon(this.icon, this.label, this.count, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Badge(
                isLabelVisible: count > 0,
                label: Text('$count'),
                backgroundColor: _P.mauve,
                textColor: Colors.white,
                child: Icon(icon, size: 30, color: _P.maroon),
              ),
              const SizedBox(height: 8),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// KARTU DOMPET SAYA
// ===========================================================================
class _WalletCard extends StatelessWidget {
  final void Function(String what) onTap;
  const _WalletCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Dompet Saya',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _WalletItem(Icons.payments_outlined, 'Saldo',
                  formatRp(_walletBalance), () => onTap('Saldo')),
              _WalletItem(Icons.monetization_on_outlined, 'Koin',
                  'Klaim Bonus', () => onTap('Koin')),
              _WalletItem(Icons.confirmation_number_outlined, 'Voucher Saya',
                  _voucherCount, () => onTap('Voucher')),
              _WalletItem(Icons.credit_score_outlined, 'PayLater', 'Limit',
                  () => onTap('PayLater')),
            ],
          ),
        ],
      ),
    );
  }
}

class _WalletItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _WalletItem(this.icon, this.title, this.subtitle, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Icon(icon, size: 28, color: _P.maroon),
              const SizedBox(height: 8),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _P.muted, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// KARTU MENU AKUN & PENGATURAN
// ===========================================================================
class _MenuItem {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _MenuItem(this.icon, this.title, this.onTap);
}

class _MenuCard extends StatelessWidget {
  final List<_MenuItem> items;
  const _MenuCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return _CardBox(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            InkWell(
              onTap: items[i].onTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(items[i].icon, size: 22, color: _P.maroon),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(items[i].title,
                          style: const TextStyle(fontSize: 14)),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.black38),
                  ],
                ),
              ),
            ),
            if (i != items.length - 1)
              const Divider(height: 1, thickness: 0.6, indent: 52),
          ],
        ],
      ),
    );
  }
}