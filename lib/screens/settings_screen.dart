import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/app_controller.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/icons.dart';
import '../widgets/common.dart';

/// Pengaturan: manajemen kategori (tambah, ubah, hapus).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _type = 'expense';

  Future<void> _openSheet([Category? existing]) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _CategorySheet(existing: existing, type: _type),
      ),
    );
  }

  Future<void> _delete(Category cat) async {
    final controller = context.read<AppController>();
    final ok = await confirmDialog(
      context,
      title: 'Hapus kategori?',
      message:
          'Kategori "${cat.name}" akan dihapus dari daftar pilihan. Riwayat transaksi yang sudah tersimpan tetap aman dan tetap menampilkan kategori ini.',
      okLabel: 'Hapus',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await controller.deleteCategory(cat);
      if (!mounted) return;
      showMessage(context, 'Kategori dihapus');
    } on AppException catch (e) {
      if (!mounted) return;
      showMessage(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final cats = c.activeCategories(_type);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openSheet(),
        backgroundColor: AppColors.purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Kategori'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 90),
          children: [
            const PageTitle('Pengaturan', subtitle: 'Kelola kategori pemasukan & pengeluaran'),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<String>(value: 'income', label: Text('Pemasukan')),
                  ButtonSegment<String>(value: 'expense', label: Text('Pengeluaran')),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
            ),
            const SizedBox(height: 14),
            if (cats.isEmpty)
              const Panel(
                child: EmptyState(
                  icon: Icons.category_rounded,
                  text: 'Belum ada kategori. Ketuk tombol Kategori untuk menambah.',
                ),
              )
            else
              for (final cat in cats)
                Panel(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      CategoryAvatar(icon: cat.iconData, color: cat.colorValue, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(cat.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, color: AppColors.ink)),
                      ),
                      IconButton(
                        tooltip: 'Ubah',
                        onPressed: () => _openSheet(cat),
                        icon: const Icon(Icons.edit_rounded, color: AppColors.blue),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        onPressed: () => _delete(cat),
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
                      ),
                    ],
                  ),
                ),
            const SectionTitle('Tentang'),
            Panel(
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: kMainGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.account_balance_wallet_rounded,
                        color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('KyWallet v1.0.0',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, color: AppColors.ink)),
                        Text('Seluruh data tersimpan offline di perangkat ini.',
                            style: TextStyle(color: AppColors.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategorySheet extends StatefulWidget {
  final Category? existing;
  final String type;

  const _CategorySheet({required this.existing, required this.type});

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  final TextEditingController _name = TextEditingController();
  late String _type;
  late int _icon;
  late int _color;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.type;
    _icon = e?.icon ?? 23;
    _color = e?.color ?? 0;
    _name.text = e?.name ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final controller = context.read<AppController>();
    final name = _name.text.trim();
    if (name.isEmpty) {
      showMessage(context, 'Nama kategori tidak boleh kosong.', error: true);
      return;
    }
    final duplicate = controller.activeCategories(_type).any((c) =>
        c.name.toLowerCase() == name.toLowerCase() && c.id != widget.existing?.id);
    if (duplicate) {
      showMessage(context, 'Kategori "$name" sudah ada.', error: true);
      return;
    }
    final cat = Category(
      id: widget.existing?.id,
      name: name,
      type: _type,
      icon: _icon,
      color: _color,
    );
    try {
      await controller.saveCategory(cat);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on AppException catch (e) {
      if (!mounted) return;
      showMessage(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = colorAt(_color);
    final editing = widget.existing != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryAvatar(icon: iconAt(_icon), color: color, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Text(editing ? 'Ubah kategori' : 'Kategori baru',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            maxLength: 24,
            decoration: const InputDecoration(
              labelText: 'Nama kategori',
              border: OutlineInputBorder(),
            ),
          ),
          if (!editing) ...[
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<String>(value: 'income', label: Text('Pemasukan')),
                  ButtonSegment<String>(value: 'expense', label: Text('Pengeluaran')),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Text('Ikon',
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < kCategoryIcons.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _icon = i),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: i == _icon ? color : color.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(kCategoryIcons[i],
                        color: i == _icon ? Colors.white : color, size: 22),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Warna',
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < kCategoryColors.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _color = i),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: kCategoryColors[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: i == _color ? AppColors.ink : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: i == _color
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.purple,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.check_rounded),
              label: Text(editing ? 'Simpan perubahan' : 'Tambah kategori'),
            ),
          ),
        ],
      ),
    );
  }
}
