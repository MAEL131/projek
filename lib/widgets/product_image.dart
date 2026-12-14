import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Menampilkan gambar produk: bisa URL (http) atau data base64 ("data:image/...").
class ProductImage extends StatefulWidget {
  final String src;
  final BoxFit fit;
  final double? width;
  final double? height;

  const ProductImage({
    super.key,
    required this.src,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  @override
  State<ProductImage> createState() => _ProductImageState();
}

class _ProductImageState extends State<ProductImage> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(covariant ProductImage old) {
    super.didUpdateWidget(old);
    if (old.src != widget.src) _decode();
  }

  void _decode() {
    if (widget.src.startsWith('data:image')) {
      try {
        _bytes = base64Decode(widget.src.split(',').last);
      } catch (_) {
        _bytes = null;
      }
    } else {
      _bytes = null;
    }
  }

  Widget _placeholder(BuildContext context, IconData icon) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: widget.width,
      height: widget.height,
      color: cs.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(icon, color: cs.onSurfaceVariant),
    );
  }

  @override
  Widget build(BuildContext context) {
    final src = widget.src;
    if (src.isEmpty) return _placeholder(context, Icons.image_outlined);

    if (src.startsWith('data:image')) {
      if (_bytes == null) return _placeholder(context, Icons.broken_image_outlined);
      return Image.memory(
        _bytes!,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _placeholder(context, Icons.broken_image_outlined),
      );
    }

    return Image.network(
      src,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      errorBuilder: (_, __, ___) => _placeholder(context, Icons.broken_image_outlined),
    );
  }
}