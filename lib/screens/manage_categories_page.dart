import 'package:flutter/material.dart';

import '../services/category_service.dart';

class ManageCategoriesPage extends StatelessWidget {
  const ManageCategoriesPage({super.key});

  Future<String?> _askName(
      BuildContext context, String title, String initial) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nama'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('Simpan')),
        ],
      ),
    );
  }

  Future<bool> _confirm(BuildContext context, String title, String msg) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(msg),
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
    return ok == true;
  }

  Future<void> _run(BuildContext context, Future<void> Function() action,
      String okMsg) async {
    final m = ScaffoldMessenger.of(context);
    try {
      await action();
      m.showSnackBar(SnackBar(content: Text(okMsg)));
    } catch (e) {
      m.showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  /// Tambah (item null) atau ubah nama (item terisi).
  /// parent null = kategori utama, terisi = sub-kategori.
  Future<void> _addOrEdit(
    BuildContext context, {
    ProductCategory? item,
    ProductCategory? parent,
    required List<ProductCategory> siblings,
  }) async {
    final title = item != null
        ? 'Edit ${parent == null ? 'Kategori' : 'Sub-kategori'}'
        : (parent == null ? 'Tambah Kategori' : 'Tambah Sub-kategori');
    final name = await _askName(context, title, item?.name ?? '');
    if (name == null || name.isEmpty || !context.mounted) return;

    final dup = siblings.any(
        (s) => s.id != item?.id && s.name.toLowerCase() == name.toLowerCase());
    if (dup) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nama sudah ada')));
      return;
    }

    await _run(
      context,
      () => item != null
          ? CategoryService.instance
              .rename(item, name, parentName: parent?.name ?? '')
          : CategoryService.instance.add(name, parentId: parent?.id ?? ''),
      'Tersimpan',
    );
  }

  Future<void> _delete(BuildContext context, ProductCategory c) async {
    final msg = c.isTop
        ? 'Hapus kategori "${c.name}" beserta sub-kategorinya? '
            'Produk yang memakainya tetap ada, tapi hanya muncul di tab Semua.'
        : 'Hapus sub-kategori "${c.name}"?';
    if (!await _confirm(context, 'Hapus?', msg)) return;
    if (!context.mounted) return;
    await _run(context, () => CategoryService.instance.delete(c), 'Dihapus');
  }

  Widget _topCard(BuildContext context, ProductCategory top,
      List<ProductCategory> subs, List<ProductCategory> tops) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(top.name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () =>
                    _addOrEdit(context, item: top, siblings: tops),
              ),
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, top),
              ),
            ],
          ),
          for (final s in subs)
            Row(
              children: [
                Icon(Icons.subdirectory_arrow_right,
                    size: 18, color: cs.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(child: Text(s.name)),
                IconButton(
                  tooltip: 'Edit',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => _addOrEdit(context,
                      item: s, parent: top, siblings: subs),
                ),
                IconButton(
                  tooltip: 'Hapus',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () => _delete(context, s),
                ),
              ],
            ),
          TextButton.icon(
            onPressed: () =>
                _addOrEdit(context, parent: top, siblings: subs),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Tambah sub-kategori'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ProductCategory>>(
      stream: CategoryService.instance.stream(),
      builder: (context, snap) {
        final all = snap.data ?? [];
        final tops = all.where((c) => c.isTop).toList();

        Widget body;
        if (snap.hasError) {
          body = Center(child: Text('Error: ${snap.error}'));
        } else if (!snap.hasData) {
          body = const Center(child: CircularProgressIndicator());
        } else if (tops.isEmpty) {
          body = const Center(child: Text('Belum ada kategori'));
        } else {
          body = ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              for (final t in tops)
                _topCard(context, t,
                    all.where((c) => c.parentId == t.id).toList(), tops),
            ],
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Kelola Kategori')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addOrEdit(context, siblings: tops),
            icon: const Icon(Icons.add),
            label: const Text('Kategori'),
          ),
          body: body,
        );
      },
    );
  }
}