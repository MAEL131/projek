import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/product.dart';
import '../services/category_service.dart';
import '../services/product_service.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/gradient_button.dart';
import '../widgets/product_image.dart';

class ProductFormPage extends StatefulWidget {
  final Product? product;
  const ProductFormPage({super.key, this.product});

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  static const _maxBytes = 700 * 1024; // agar dokumen Firestore tetap < 1 MB

  final _formKey = GlobalKey<FormState>();
  final _service = ProductService();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _desc;
  late final TextEditingController _brand;
  late final TextEditingController _image; // URL gambar (opsional)

  String? _category;
  String _subcategory = '';
  bool _featured = false;
  late final Stream<List<ProductCategory>> _catStream =
      CategoryService.instance.stream();

  String? _picked; // gambar dari galeri/kamera (data:image/...;base64,...)
  bool _loading = false;

  bool get _isEdit => widget.product != null;
  String get _currentImage => _picked ?? _image.text.trim();

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _price = TextEditingController(text: p == null ? '' : '${p.price}');
    _stock = TextEditingController(text: p == null ? '' : '${p.stock}');
    _desc = TextEditingController(text: p?.description ?? '');
    _brand = TextEditingController(text: p?.brand ?? '');
    _image = TextEditingController();
    _category = p?.category;
    _subcategory = p?.subcategory ?? '';
    _featured = p?.featured ?? false;

    final img = p?.imageUrl ?? '';
    if (img.startsWith('data:image')) {
      _picked = img;
    } else {
      _image.text = img;
    }

    // kalau user mengetik URL, buang gambar dari galeri
    _image.addListener(() {
      if (_image.text.trim().isNotEmpty && _picked != null) {
        setState(() => _picked = null);
      } else {
        setState(() {}); // refresh preview
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _stock.dispose();
    _desc.dispose();
    _brand.dispose();
    _image.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final x = await ImagePicker().pickImage(
        source: source,
        maxWidth: 800,
        imageQuality: 70,
      );
      if (x == null) return;

      final bytes = await x.readAsBytes();
      if (bytes.length > _maxBytes) {
        _snack('Gambar terlalu besar (maks 700 KB). Pilih gambar lain.');
        return;
      }
      final mime =
          x.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';

      _image.clear(); // kosongkan URL dulu
      setState(() => _picked = 'data:$mime;base64,${base64Encode(bytes)}');
    } catch (e) {
      _snack('Gagal memilih gambar: $e');
    }
  }

  void _showPickerSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            if (!kIsWeb)
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Ambil foto'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
            if (_currentImage.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Hapus gambar'),
                onTap: () {
                  Navigator.pop(ctx);
                  _image.clear();
                  setState(() => _picked = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final p = Product(
        id: widget.product?.id ?? '',
        name: _name.text.trim(),
        price: int.parse(_price.text.replaceAll('.', '').trim()),
        stock: int.parse(_stock.text.trim()),
        category: _category!,
        subcategory: _subcategory,
        brand: _brand.text.trim(),
        featured: _featured,
        description: _desc.text.trim(),
        imageUrl: _currentImage,
        sellerId: widget.product?.sellerId ?? uid,
      );
      if (_isEdit) {
        await _service.update(p);
      } else {
        await _service.add(p);
      }
      nav.pop();
      messenger.showSnackBar(
        SnackBar(
            content:
                Text(_isEdit ? 'Produk diperbarui' : 'Produk ditambahkan')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _imagePicker() {
    final cs = Theme.of(context).colorScheme;
    final img = _currentImage;

    return InkWell(
      onTap: _showPickerSheet,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 190,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withOpacity(0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: img.isEmpty
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined, size: 42, color: cs.primary),
                  const SizedBox(height: 8),
                  const Text('Tambah foto produk',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  Text('Ketuk untuk memilih',
                      style: TextStyle(
                          color: cs.onSurfaceVariant, fontSize: 12)),
                ],
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  ProductImage(src: img, fit: BoxFit.cover),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: FilledButton.tonalIcon(
                      onPressed: _showPickerSheet,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Ubah'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  /// Dropdown Kategori + Sub-kategori (isinya dari Kelola Kategori).
  Widget _categoryFields() {
    return StreamBuilder<List<ProductCategory>>(
      stream: _catStream,
      builder: (context, snap) {
        final all = snap.data ?? [];
        final tops = all.where((c) => c.isTop).toList();
        final topNames = tops.map((c) => c.name).toList();
        final catValue = topNames.contains(_category) ? _category : null;
        final selected = tops.where((c) => c.name == catValue);
        final subNames = selected.isEmpty
            ? <String>[]
            : all
                .where((c) => c.parentId == selected.first.id)
                .map((c) => c.name)
                .toList();
        final subValue = subNames.contains(_subcategory) ? _subcategory : '';

        return Column(
          children: [
            DropdownButtonFormField<String>(
              value: catValue,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: topNames
                  .map((n) => DropdownMenuItem(value: n, child: Text(n)))
                  .toList(),
              validator: (v) => v == null ? 'Pilih kategori' : null,
              onChanged: (v) => setState(() {
                _category = v;
                _subcategory = '';
              }),
            ),
            if (subNames.isNotEmpty) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: ValueKey(catValue),
                value: subValue,
                decoration: const InputDecoration(
                  labelText: 'Sub-kategori (opsional)',
                  prefixIcon: Icon(Icons.subdirectory_arrow_right),
                ),
                items: [
                  const DropdownMenuItem(
                      value: '', child: Text('Tanpa sub-kategori')),
                  ...subNames.map(
                      (n) => DropdownMenuItem(value: n, child: Text(n))),
                ],
                onChanged: (v) => setState(() => _subcategory = v ?? ''),
              ),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Produk' : 'Tambah Produk')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _imagePicker(),
              const SizedBox(height: 18),
              CustomTextField(
                controller: _name,
                label: 'Nama produk',
                icon: Icons.label_outline,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama wajib diisi'
                    : null,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                controller: _price,
                label: 'Harga (Rp)',
                icon: Icons.payments_outlined,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').replaceAll('.', '').trim());
                  if (n == null || n <= 0) return 'Masukkan harga yang valid';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              CustomTextField(
                controller: _stock,
                label: 'Stok',
                icon: Icons.inventory_2_outlined,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null || n < 0) return 'Masukkan stok yang valid';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              _categoryFields(),
              const SizedBox(height: 14),
              CustomTextField(
                controller: _brand,
                label: 'Merek / brand (opsional)',
                icon: Icons.sell_outlined,
              ),
              const SizedBox(height: 14),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tampilkan di Produk Unggulan'),
                value: _featured,
                onChanged: (v) => setState(() => _featured = v),
              ),
              const SizedBox(height: 6),
              CustomTextField(
                controller: _desc,
                label: 'Deskripsi',
                icon: Icons.notes,
                maxLines: 3,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                controller: _image,
                label: 'Atau tempel URL gambar (opsional)',
                icon: Icons.link,
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 24),
              GradientButton(
                text: _isEdit ? 'Simpan Perubahan' : 'Tambah Produk',
                loading: _loading,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}