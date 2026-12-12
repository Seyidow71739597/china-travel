import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../services/photo_service.dart';
import '../../services/video_player_source.dart';
import '../../state/app_controller.dart';
import '../panels/photo_view.dart';
import '../qa/answer_input.dart';
import '../qa/qa_widgets.dart';
import '../theme.dart';
import 'file_format.dart';

/// «1:05», «1:02:03».
String formatDuration(int ms) {
  final s = (ms / 1000).round();
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = (s % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$sec' : '$m:$sec';
}

/// Ululyk we dowamlylyk (bilinýäni).
String mediaInfo(AnswerAttachment a) => [
      if (a.size > 0) formatSize(a.size),
      if (a.durationMs != null) formatDuration(a.durationMs!),
    ].join(' · ');

/// Surat çekmek / galereýadan, wideo düşürmek / galereýadan. Saýlananlar [onPicked] arkaly berilýär.
/// Açarlar: `<prefix>-camera`, `-gallery`, `-video-camera`, `-video-gallery`.
class MediaAddButtons extends StatelessWidget {
  const MediaAddButtons({super.key, required this.keyPrefix, required this.onPicked, this.extra = const []});
  final String keyPrefix;
  final Future<void> Function(List<AnswerAttachment>) onPicked;
  final List<Widget> extra;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final app = context.read<AppController>();
    Future<void> run(Future<List<AnswerAttachment>> f) async {
      final picked = await f;
      if (picked.isNotEmpty) await onPicked(picked);
    }

    Widget btn(String key, String tip, IconData icon, VoidCallback f) => IconButton(
          key: ValueKey('$keyPrefix-$key'),
          tooltip: tip,
          icon: Icon(icon, size: 18, color: kBlue),
          onPressed: f,
        );
    return Wrap(children: [
      btn('camera', l.takePhoto, LucideIcons.camera, () => run(app.pickPhotoAttachments(PhotoSource.camera))),
      btn('gallery', l.fromGallery, LucideIcons.images, () => run(app.pickPhotoAttachments(PhotoSource.gallery))),
      btn('video-camera', l.videoRecord, LucideIcons.video, () => run(app.pickVideoAttachments(PhotoSource.camera))),
      btn('video-gallery', l.videoGallery, LucideIcons.film, () => run(app.pickVideoAttachments(PhotoSource.gallery))),
      ...extra,
    ]);
  }
}

/// Suratlar we wideolar kiçi suratda (wideoda oýnat nyşany we dowamlylyk). Basylsa doly görnüş:
/// düşündiriş, wideo oýnatmak, aýyrmak. [onCaption]/[onRemove] null bolsa diňe görmek.
class MediaStrip extends StatelessWidget {
  const MediaStrip({super.key, required this.items, this.onCaption, this.onRemove});
  final List<AnswerAttachment> items;
  final Future<void> Function(String id, String caption)? onCaption;
  final Future<void> Function(String id)? onRemove;

  @override
  Widget build(BuildContext context) {
    final media = [
      for (final x in items)
        if (x.isMedia) x
    ];
    if (media.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: media.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final x = media[i];
          return GestureDetector(
            key: ValueKey('media-${x.id}'),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => MediaViewerScreen(attachment: x, onCaption: onCaption, onRemove: onRemove))),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(kButtonRadius),
              child: SizedBox(
                width: 76,
                height: 76,
                child: x.kind == AttachmentKind.video
                    ? ColoredBox(
                        color: const Color(0xFF1F2937),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(LucideIcons.circlePlay, color: Colors.white, size: 28),
                          if (x.durationMs != null)
                            Text(formatDuration(x.durationMs!),
                                style: const TextStyle(color: Colors.white, fontSize: 12)),
                        ]),
                      )
                    : photoImage(x.photoPath!, fit: BoxFit.cover),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Doly görnüş: surat ýa-da wideo oýnadyjy, ululyk/dowamlylyk, düşündiriş, aýyrmak.
class MediaViewerScreen extends StatefulWidget {
  const MediaViewerScreen({super.key, required this.attachment, this.onCaption, this.onRemove});
  final AnswerAttachment attachment;
  final Future<void> Function(String id, String caption)? onCaption;
  final Future<void> Function(String id)? onRemove;

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  late final _caption = TextEditingController(text: widget.attachment.caption);
  final _deb = Debounce();

  @override
  void dispose() {
    _deb.flush();
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final a = widget.attachment;
    final info = mediaInfo(a);
    final onCaption = widget.onCaption, onRemove = widget.onRemove;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          if (onRemove != null)
            IconButton(
              key: const ValueKey('media-delete'),
              tooltip: l.delete,
              icon: const Icon(LucideIcons.trash2),
              onPressed: () async {
                if (!await confirmQaDelete(context, l.mediaDeleteConfirm)) return;
                await onRemove(a.id);
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: Center(
            child: a.kind == AttachmentKind.video
                ? _VideoView(path: a.photoPath!)
                : InteractiveViewer(child: photoImage(a.photoPath!)),
          ),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: SafeArea(
            top: false,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (info.isNotEmpty) Text(info, style: const TextStyle(color: kGrey)),
              TextField(
                key: const ValueKey('media-caption'),
                controller: _caption,
                readOnly: onCaption == null,
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(labelText: l.mediaCaption),
                onChanged: onCaption == null ? null : (s) => _deb(() => onCaption(a.id, s)),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Programmanyň içinde wideo: oýnat/sakla, ilerleme. Açylmasa düşündiriş (programma doňmaýar).
class _VideoView extends StatefulWidget {
  const _VideoView({required this.path});
  final String path;

  @override
  State<_VideoView> createState() => _VideoViewState();
}

class _VideoViewState extends State<_VideoView> {
  VideoPlayerController? _c;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final c = videoController(widget.path);
      _c = c;
      await c.initialize().timeout(const Duration(seconds: 20));
      c.addListener(() {
        if (mounted) setState(() {});
      });
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    unawaited(_c?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = _c;
    if (failed) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(LucideIcons.videoOff, color: Colors.white54, size: 40),
        const SizedBox(height: 8),
        Text(l.videoError, style: const TextStyle(color: Colors.white70)),
      ]);
    }
    if (c == null || !c.value.isInitialized) return const CircularProgressIndicator(color: Colors.white);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Flexible(child: AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c))),
      VideoProgressIndicator(c, allowScrubbing: true),
      IconButton(
        key: const ValueKey('media-play'),
        iconSize: 40,
        color: Colors.white,
        icon: Icon(c.value.isPlaying ? LucideIcons.circlePause : LucideIcons.circlePlay),
        onPressed: () => c.value.isPlaying ? c.pause() : c.play(),
      ),
    ]);
  }
}

/// Satyn alyş kaydynyň (taslama, liniýa, üpjünçi, teklip) suratlary we wideolary.
class ProcMediaCard extends StatelessWidget {
  const ProcMediaCard({super.key, required this.ownerId, required this.keyPrefix});
  final String ownerId;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final items = proc.media(ownerId);
    final editable = proc.mediaEditable(ownerId);
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(l.mediaTitle, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600))),
            if (editable) MediaAddButtons(keyPrefix: keyPrefix, onPicked: (atts) => proc.addMedia(ownerId, atts)),
          ]),
          if (items.isEmpty)
            Text(l.mediaEmpty, style: text.bodySmall?.copyWith(color: kGrey))
          else
            MediaStrip(
              items: items,
              onCaption: editable ? (id, s) => proc.setMediaCaption(ownerId, id, s) : null,
              onRemove: editable ? (id) => proc.removeMedia(ownerId, id) : null,
            ),
        ]),
      ),
    );
  }
}
