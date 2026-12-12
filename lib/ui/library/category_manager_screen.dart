import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/library.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../theme.dart';

/// Hazır kategoriler (değişmez) ve kullanıcının kategorileri (ekle, adını değiştir, poz).
class CategoryManagerScreen extends StatelessWidget {
  const CategoryManagerScreen({super.key});

  Future<String?> _askName(BuildContext context, String title, [String initial = '']) =>
      showDialog<String>(context: context, builder: (_) => _NameDialog(title: title, initial: initial));

  Future<void> _delete(BuildContext context, AppController c, DocCategory cat) async {
    final l = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l.deleteCategoryConfirm(docCategoryLabel(l, cat))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
          TextButton(
            key: const ValueKey('confirm-delete-cat'),
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok == true) await c.library.deleteCategory(cat.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final lib = c.library;
    return Scaffold(
      appBar: AppBar(title: Text(l.manageCategories)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('cat-add'),
        onPressed: () async {
          final name = await _askName(context, l.newCategory);
          if (name != null && name.isNotEmpty) await lib.addCategory(name);
        },
        icon: const Icon(LucideIcons.plus),
        label: Text(l.newCategory),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
        for (final cat in lib.categories)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(cat.isCustom ? LucideIcons.folder : LucideIcons.folderLock, color: kBlue),
              title: Text(docCategoryLabel(l, cat)),
              subtitle: Text('${lib.docs.where((d) => d.categoryId == cat.id).length}'),
              trailing: !cat.isCustom
                  ? null
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        key: ValueKey('cat-rename-${cat.id}'),
                        tooltip: l.rename,
                        icon: const Icon(LucideIcons.pencil, size: 20, color: kGrey),
                        onPressed: () async {
                          final name = await _askName(context, l.rename, cat.nameTk);
                          if (name != null && name.isNotEmpty) await lib.renameCategory(cat.id, name);
                        },
                      ),
                      IconButton(
                        key: ValueKey('cat-delete-${cat.id}'),
                        tooltip: l.delete,
                        icon: const Icon(LucideIcons.trash2, size: 20, color: kGrey),
                        onPressed: () => _delete(context, c, cat),
                      ),
                    ]),
            ),
          ),
      ]),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.initial});
  final String title;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const ValueKey('cat-name'),
        controller: _name,
        autofocus: true,
        decoration: InputDecoration(labelText: l.categoryName),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        TextButton(
          key: const ValueKey('cat-save'),
          onPressed: () => Navigator.pop(context, _name.text.trim()),
          child: Text(l.save),
        ),
      ],
    );
  }
}
