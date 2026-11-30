import 'package:material_ui/material_ui.dart';

import '../models/monitor_item.dart';

class ItemFormResult {
  const ItemFormResult(this.label, this.url);
  final String label;
  final String url;
}

/// Dialog tambah/ubah item. [initial] null = tambah baru.
Future<ItemFormResult?> showItemFormDialog(
  BuildContext context, {
  MonitorItem? initial,
}) {
  return showDialog<ItemFormResult>(
    context: context,
    builder: (_) => _ItemFormDialog(initial: initial),
  );
}

class _ItemFormDialog extends StatefulWidget {
  const _ItemFormDialog({this.initial});
  final MonitorItem? initial;

  @override
  State<_ItemFormDialog> createState() => _ItemFormDialogState();
}

class _ItemFormDialogState extends State<_ItemFormDialog> {
  late final TextEditingController _label =
      TextEditingController(text: widget.initial?.label ?? '');
  late final TextEditingController _url =
      TextEditingController(text: widget.initial?.url ?? '');
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _label.dispose();
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initial != null;
    return AlertDialog(
      title: Text(editing ? 'Edit Data' : 'Tambah Data'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _label,
                decoration: const InputDecoration(
                  labelText: 'Label',
                  hintText: 'mis. Kamar Saya',
                ),
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Label wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _url,
                decoration: const InputDecoration(
                  labelText: 'URL lengkap atau kode Bed',
                  hintText: 'mis. A1234-B',
                  helperText:
                      'Kode Bed otomatis dibuat menjadi URL GAS',
                  helperMaxLines: 2,
                ),
                keyboardType: TextInputType.url,
                autocorrect: false,
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return 'URL atau kode Bed wajib diisi';
                  if (t.contains(RegExp(r'\s'))) return 'Tidak boleh ada spasi';
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              ItemFormResult(_label.text.trim(), buildUrlFromInput(_url.text)),
            );
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
