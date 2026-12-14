import 'package:flutter/material.dart';

import '../models/order_model.dart';
import '../models/review.dart';
import '../services/review_service.dart';

class StarRow extends StatelessWidget {
  final double rating;
  final double size;
  const StarRow({super.key, required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final v = rating - i;
        final icon = v >= 1
            ? Icons.star
            : (v >= 0.5 ? Icons.star_half : Icons.star_border);
        return Icon(icon, size: size, color: Colors.amber);
      }),
    );
  }
}

/// Daftar ulasan di halaman detail produk.
class ReviewSection extends StatelessWidget {
  final String productId;
  const ReviewSection({super.key, required this.productId});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return StreamBuilder<List<Review>>(
      stream: ReviewService.instance.streamForProduct(productId),
      builder: (context, snap) {
        final list = snap.data ?? [];
        final avg = list.isEmpty
            ? 0.0
            : list.fold<int>(0, (s, r) => s + r.rating) / list.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Ulasan',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const Spacer(),
                if (list.isNotEmpty) ...[
                  StarRow(rating: avg),
                  const SizedBox(width: 6),
                  Text('${avg.toStringAsFixed(1)} (${list.length})',
                      style: TextStyle(
                          color: cs.onSurfaceVariant, fontSize: 12)),
                ],
              ],
            ),
            const SizedBox(height: 8),
            if (list.isEmpty)
              Text('Belum ada ulasan.',
                  style: TextStyle(color: cs.onSurfaceVariant))
            else
              for (final r in list.take(10))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(r.buyerName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(width: 8),
                          StarRow(rating: r.rating.toDouble(), size: 14),
                        ],
                      ),
                      if (r.comment.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(r.comment),
                        ),
                    ],
                  ),
                ),
          ],
        );
      },
    );
  }
}

/// Tombol "Beri ulasan" per item pesanan yang sudah selesai.
class ReviewButton extends StatelessWidget {
  final OrderModel order;
  final OrderItem item;
  const ReviewButton({super.key, required this.order, required this.item});

  @override
  Widget build(BuildContext context) {
    if (item.productId.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<bool>(
      stream: ReviewService.instance.hasReviewed(order.id, item.productId),
      builder: (context, snap) {
        if (snap.data == true) {
          return const Text('Sudah diulas',
              style: TextStyle(color: Colors.grey, fontSize: 12));
        }
        return TextButton(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => _ReviewDialog(order: order, item: item),
          ),
          child: const Text('Beri ulasan'),
        );
      },
    );
  }
}

class _ReviewDialog extends StatefulWidget {
  final OrderModel order;
  final OrderItem item;
  const _ReviewDialog({required this.order, required this.item});

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  final _c = TextEditingController();
  int _rating = 5;
  bool _saving = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await ReviewService.instance.add(
        orderId: widget.order.id,
        productId: widget.item.productId,
        rating: _rating,
        comment: _c.text.trim(),
      );
      nav.pop();
      messenger.showSnackBar(
          const SnackBar(content: Text('Terima kasih atas ulasanmu')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengirim: $e')));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item.title, maxLines: 2),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              return IconButton(
                onPressed: () => setState(() => _rating = i + 1),
                icon: Icon(
                  i < _rating ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 32,
                ),
              );
            }),
          ),
          TextField(
            controller: _c,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Tulis ulasan (opsional)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Batal')),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Kirim'),
        ),
      ],
    );
  }
}