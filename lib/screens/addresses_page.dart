import 'package:flutter/material.dart';

import '../models/address.dart';
import '../services/address_service.dart';

class AddressesPage extends StatelessWidget {
  /// true: dipakai dari checkout, ketuk alamat untuk memilihnya.
  final bool pickMode;
  const AddressesPage({super.key, this.pickMode = false});

  void _openForm(BuildContext context, Address? a, bool first) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _AddressForm(address: a, makeDefault: first),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final svc = AddressService.instance;

    return StreamBuilder<List<Address>>(
      stream: svc.stream(),
      builder: (context, snap) {
        final list = snap.data ?? [];
        return Scaffold(
          appBar:
              AppBar(title: Text(pickMode ? 'Pilih Alamat' : 'Alamat Saya')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(context, null, list.isEmpty),
            icon: const Icon(Icons.add),
            label: const Text('Tambah Alamat'),
          ),
          body: snap.hasError
              ? Center(child: Text('Error: ${snap.error}'))
              : snap.connectionState == ConnectionState.waiting
                  ? const Center(child: CircularProgressIndicator())
                  : list.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.location_off_outlined,
                                  size: 72, color: cs.outline),
                              const SizedBox(height: 12),
                              const Text('Belum ada alamat tersimpan',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                          itemCount: list.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) {
                            final a = list[i];
                            return InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: pickMode
                                  ? () => Navigator.pop(context, a)
                                  : null,
                              child: Ink(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: cs.surfaceContainerHighest
                                      .withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(a.label,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700)),
                                              if (a.isDefault) ...[
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 8,
                                                      vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: cs.primary
                                                        .withOpacity(0.15),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                  child: Text('Utama',
                                                      style: TextStyle(
                                                          color: cs.primary,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight
                                                                  .w700)),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text('${a.recipient} • ${a.phone}'),
                                          const SizedBox(height: 2),
                                          Text(a.address,
                                              style: TextStyle(
                                                  color:
                                                      cs.onSurfaceVariant)),
                                        ],
                                      ),
                                    ),
                                    if (!pickMode)
                                      PopupMenuButton<String>(
                                        onSelected: (v) async {
                                          final messenger =
                                              ScaffoldMessenger.of(context);
                                          if (v == 'edit') {
                                            _openForm(context, a, false);
                                          } else if (v == 'default') {
                                            await svc.setDefault(a.id);
                                          } else if (v == 'delete') {
                                            await svc.delete(a.id);
                                            messenger.showSnackBar(
                                                const SnackBar(
                                                    content: Text(
                                                        'Alamat dihapus')));
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          const PopupMenuItem(
                                              value: 'edit',
                                              child: Text('Edit')),
                                          if (!a.isDefault)
                                            const PopupMenuItem(
                                                value: 'default',
                                                child:
                                                    Text('Jadikan utama')),
                                          const PopupMenuItem(
                                              value: 'delete',
                                              child: Text('Hapus')),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
        );
      },
    );
  }
}

class _AddressForm extends StatefulWidget {
  final Address? address;
  final bool makeDefault;
  const _AddressForm({this.address, this.makeDefault = false});

  @override
  State<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<_AddressForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _label;
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _addr;
  late bool _default;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final a = widget.address;
    _label = TextEditingController(text: a?.label ?? '');
    _name = TextEditingController(text: a?.recipient ?? '');
    _phone = TextEditingController(text: a?.phone ?? '');
    _addr = TextEditingController(text: a?.address ?? '');
    _default = a?.isDefault ?? widget.makeDefault;
  }

  @override
  void dispose() {
    _label.dispose();
    _name.dispose();
    _phone.dispose();
    _addr.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await AddressService.instance.save(Address(
        id: widget.address?.id ?? '',
        label: _label.text.trim(),
        recipient: _name.text.trim(),
        phone: _phone.text.trim(),
        address: _addr.text.trim(),
        isDefault: _default,
      ));
      nav.pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec(String l, IconData i) => InputDecoration(
        labelText: l,
        prefixIcon: Icon(i),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      );

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            Text(widget.address == null ? 'Tambah Alamat' : 'Edit Alamat',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _label,
              decoration: _dec('Label (mis. Rumah, Kantor)', Icons.label_outline),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Label wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: _dec('Nama penerima', Icons.person_outline),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: _dec('No. HP', Icons.phone_outlined),
              validator: (v) =>
                  (v ?? '').trim().length < 9 ? 'No. HP tidak valid' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addr,
              maxLines: 3,
              decoration: _dec('Alamat lengkap', Icons.location_on_outlined),
              validator: (v) => (v == null || v.trim().length < 8)
                  ? 'Alamat terlalu pendek'
                  : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Jadikan alamat utama'),
              value: _default,
              onChanged: (v) => setState(() => _default = v),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Simpan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}