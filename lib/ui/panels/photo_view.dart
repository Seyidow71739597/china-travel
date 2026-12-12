import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';

/// Web'de yol tarayıcı adresidir (blob:), telefonda dosya yolu.
Widget photoImage(String path, {BoxFit fit = BoxFit.contain}) => kIsWeb
    ? Image.network(path, fit: fit, errorBuilder: _broken)
    : Image.file(File(path), fit: fit, errorBuilder: _broken);

Widget _broken(BuildContext _, Object __, StackTrace? ___) =>
    const ColoredBox(color: Color(0xFFF3F4F6), child: Center(child: Icon(LucideIcons.imageOff)));

/// Tam ekran fotoğraf; sağ üstte silme.
Future<void> showPhoto(BuildContext context, String placeId, String path) =>
    showPhotoView(context, path, () => context.read<AppController>().removePhoto(placeId, path));

/// Tam ekran fotoğraf; silme düğmesi [onDelete] çağırır (yer ya da cevap fotoğrafı). [onDelete] yoksa düğme de yok.
Future<void> showPhotoView(BuildContext context, String path, VoidCallback? onDelete) => Navigator.of(context).push(
      MaterialPageRoute(builder: (ctx) {
        final l = AppLocalizations.of(ctx)!;
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            actions: [
              if (onDelete != null)
                IconButton(
                  key: const ValueKey('delete-photo'),
                  tooltip: l.deletePhoto,
                  icon: const Icon(LucideIcons.trash2),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onDelete();
                  },
                ),
            ],
          ),
          body: Center(child: InteractiveViewer(child: photoImage(path))),
        );
      }),
    );
