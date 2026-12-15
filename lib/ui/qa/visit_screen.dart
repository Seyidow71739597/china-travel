import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../services/photo_service.dart';
import '../../state/app_controller.dart';
import '../../state/qa_controller.dart';
import '../files/attachment_tile.dart';
import '../files/doc_badge.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../panels/photo_view.dart';
import '../proc/answer_review_screen.dart';
import '../theme.dart';
import '../files/media_widgets.dart';
import 'answer_input.dart';
import 'compare_screen.dart';
import 'qa_widgets.dart';

/// Duşuşyk: ilerleme, durum, her sorunun cevabı (otomatik kayıt), not ve täzeden gerek.
class VisitScreen extends StatefulWidget {
  const VisitScreen({super.key, required this.visitId, this.focusQuestionId});
  final String visitId;

  /// Arama ya da garaşylýanlar listesinden gelindiyse bu soru açılır ve vurgulanır.
  final String? focusQuestionId;

  @override
  State<VisitScreen> createState() => _VisitScreenState();
}

class _VisitScreenState extends State<VisitScreen> {
  bool saved = false;
  final _scaffold = GlobalKey<ScaffoldState>();

  /// Ekranda gösterilen sorunun sırası.
  late int _index = () {
    final qs = context.read<AppController>().qa.visitById(widget.visitId)?.questions ?? const <VisitQuestion>[];
    final i = qs.indexWhere((q) => q.id == widget.focusQuestionId);
    return i < 0 ? 0 : i;
  }();

  void _go(int i) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _index = i);
  }

  /// Başka bir duşuşygy seçtirip yan yana karşılaştırır: önce aynı yer, sonra başka yerler (yer adıyla).
  Future<void> _compare(Visit v) async {
    final l = AppLocalizations.of(context)!;
    final others = [
      for (final x in _qa.visitsFor(v.locationId))
        if (x.id != v.id) x
    ];
    final elsewhere = [
      for (final x in _qa.visits)
        if (x.locationId != v.locationId) x
    ]..sort((a, b) => b.plannedAt.compareTo(a.plannedAt));
    Widget tile(BuildContext ctx, Visit x, {bool place = false}) => ListTile(
          key: ValueKey('compare-pick-${x.id}'),
          leading: const Icon(LucideIcons.briefcaseBusiness, color: kBlue),
          title: Text(x.title.isEmpty ? l.visitUntitled : x.title),
          subtitle: Text([
            if (place) x.locationName,
            formatDate(x.plannedAt),
            visitStatusLabel(l, x.status),
          ].join(' · ')),
          onTap: () => Navigator.pop(ctx, x.id),
        );
    Widget header(BuildContext ctx, String s) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Text(s, style: Theme.of(ctx).textTheme.labelLarge?.copyWith(color: kGrey)),
        );
    final other = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.75),
          child: ListView(shrinkWrap: true, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(l.comparePick, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            if (elsewhere.isNotEmpty) header(ctx, l.compareSamePlace),
            if (others.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Text(l.compareNoOther, style: const TextStyle(color: kGrey)),
              ),
            for (final x in others) tile(ctx, x),
            if (elsewhere.isNotEmpty) ...[
              header(ctx, l.compareOtherPlaces),
              for (final x in elsewhere) tile(ctx, x, place: true),
            ],
          ]),
        ),
      ),
    );
    if (other == null || !mounted) return;
    // eski olan solda
    final o = _qa.visitById(other)!;
    final (a, b) = o.plannedAt.isAfter(v.plannedAt) ? (v.id, o.id) : (o.id, v.id);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CompareScreen(visitA: a, visitB: b)));
  }

  final _notesDebounce = Debounce();
  late final TextEditingController _notes;
  late final QaController _qa;

  // açılışta: not alanı yalnız son soruda çizilir, kapanırken tembel oluşturma context'e erişemez
  @override
  void initState() {
    super.initState();
    _qa = context.read<AppController>().qa;
    _notes = TextEditingController(text: _qa.visitById(widget.visitId)?.notes);
  }

  /// Her kayıttan sonra «Ýatda saklandy» görünür.
  Future<void> _save(Future<void> f) async {
    await f;
    if (mounted) setState(() => saved = true);
  }

  @override
  void dispose() {
    _notesDebounce.flush();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _complete(Visit v) async {
    final l = AppLocalizations.of(context)!;
    final left = v.progress.requiredLeft;
    if (left > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(l.visitCompleteConfirm(left)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
            TextButton(
              key: const ValueKey('visit-complete-confirm'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.visitCompleteAnyway),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await _save(_qa.setVisitStatus(v.id, VisitStatus.completed));
    // satyn alyş duşuşygy: jogaplary üpjünçiniň soragnamasyna geçirmegi teklip edýär
    if (v.proc == null || !mounted) return;
    final name = context.read<AppController>().procurement.supplierById(v.proc!.supplierId)?.details.name ?? '';
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l.lvTransferQ(name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.answerNo)),
          FilledButton(
            key: const ValueKey('lv-transfer-yes'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.lvTransfer),
          ),
        ],
      ),
    );
    if (go == true) await _transfer(v);
  }

  /// Jogaplary soragnama geçirmek: Word importynyň syn ekrany; gulplanan taslamada habar.
  Future<void> _transfer(Visit v) async {
    final l = AppLocalizations.of(context)!;
    final app = context.read<AppController>();
    void say(String m) => ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(m)));
    if (!app.canTransferVisit(v.id)) return say(l.lvLocked);
    final imp = app.visitAnswerImport(v.id);
    if (imp == null) return;
    final n = await Navigator.of(context).push<int>(MaterialPageRoute(builder: (_) => AnswerReviewScreen(imp: imp)));
    if (n != null && mounted) say(l.impSaved(n));
  }

  Future<void> _edit(Visit v) async {
    final l = AppLocalizations.of(context)!;
    final r = await showDialog<(String, DateTime)>(
      context: context,
      builder: (_) => VisitDialog(plan: true, title: l.visitEdit, initialTitle: v.title, initialDate: v.plannedAt),
    );
    if (r != null) await _save(_qa.updateVisit(v.id, title: r.$1, plannedAt: r.$2));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final v = context.watch<AppController>().qa.visitById(widget.visitId);
    if (v == null) return Scaffold(appBar: AppBar());
    final p = v.progress;
    final text = Theme.of(context).textTheme;
    final locked = _qa.isLocked(v.id);
    final qs = v.questions;
    final current = qs.isEmpty ? 0 : _index.clamp(0, qs.length - 1);

    return Scaffold(
      key: _scaffold,
      appBar: AppBar(
        // sol panel varken AppBar kendiliğinden ☰ koyar; geri ok kalsın (panel üst çubuktaki düğmeyle açılır)
        leading: Navigator.of(context).canPop() ? const BackButton() : null,
        // uzyn at (meselem «Üpjünçi — Liniýa») iki setire çenli
        title: Text(v.title.isEmpty ? l.visitUntitled : v.title,
            maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, height: 1.2)),
        actions: [
          // yalnız ✓: dar telefonda başlık kırpılmasın
          if (saved)
            Tooltip(
              key: const ValueKey('visit-saved'),
              message: l.visitSaved,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(LucideIcons.check, size: 20, color: Color(0xFF10B981)),
              ),
            ),
          IconButton(
            key: const ValueKey('visit-compare'),
            tooltip: l.compareTitle,
            icon: const Icon(LucideIcons.gitCompareArrows),
            onPressed: () => _compare(v),
          ),
          if (v.proc != null)
            IconButton(
              key: const ValueKey('visit-transfer'),
              tooltip: l.lvTransfer,
              icon: const Icon(LucideIcons.fileInput),
              onPressed: () => _transfer(v),
            ),
          // «Üýtget» hem şu menýuda: başlyga ýer galsyn
          PopupMenuButton<Object>(
            key: const ValueKey('visit-status'),
            tooltip: l.visitStatus,
            icon: const Icon(LucideIcons.ellipsisVertical),
            initialValue: v.status,
            onSelected: (s) => s is VisitStatus ? _save(_qa.setVisitStatus(v.id, s)) : _edit(v),
            itemBuilder: (_) => [
              PopupMenuItem(
                key: const ValueKey('visit-edit'),
                value: 'edit',
                child: Row(children: [
                  const Icon(LucideIcons.pencil, size: 18),
                  const SizedBox(width: 12),
                  Text(l.visitEdit),
                ]),
              ),
              const PopupMenuDivider(),
              for (final s in VisitStatus.values)
                PopupMenuItem(key: ValueKey('visit-status-${s.name}'), value: s, child: Text(visitStatusLabel(l, s))),
            ],
          ),
        ],
      ),
      drawer: _panel(v, p, current),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _bar(v, p, current),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey('vs-scroll-$current'),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (locked)
                Container(
                  key: const ValueKey('visit-locked'),
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                  decoration: BoxDecoration(color: kIconBg, borderRadius: BorderRadius.circular(kButtonRadius)),
                  child: Row(children: [
                    const Icon(LucideIcons.lock, size: 18, color: kGrey),
                    const SizedBox(width: 8),
                    Expanded(child: Text(l.visitLocked, style: text.bodySmall)),
                    TextButton(
                      key: const ValueKey('visit-reopen'),
                      onPressed: () => _save(_qa.setVisitStatus(v.id, VisitStatus.inProgress)),
                      child: Text(l.visitReopen),
                    ),
                  ]),
                ),
              if (v.status == VisitStatus.planned)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: FilledButton.icon(
                    key: const ValueKey('visit-begin'),
                    onPressed: () => _save(_qa.setVisitStatus(v.id, VisitStatus.inProgress)),
                    icon: const Icon(LucideIcons.play),
                    label: Text(l.visitBegin),
                  ),
                ),
              if (qs.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l.visitNoQuestions, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
                )
              else ...[
                // yalnız bu soru çizilir: yüzlerce soruluk görüşmede de ekran hafif kalır
                _AnswerCard(
                    key: ValueKey('vq-card-${qs[current].id}'),
                    visitId: v.id,
                    q: qs[current],
                    save: _save,
                    locked: locked,
                    highlight: qs[current].id == widget.focusQuestionId),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('vs-prev'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                      onPressed: current == 0 ? null : () => _go(current - 1),
                      icon: const Icon(LucideIcons.chevronLeft),
                      label: Text(l.vsPrev),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey('vs-next'),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                      iconAlignment: IconAlignment.end,
                      onPressed: current == qs.length - 1 ? null : () => _go(current + 1),
                      icon: const Icon(LucideIcons.chevronRight),
                      label: Text(l.vsNext),
                    ),
                  ),
                ]),
              ],
              // görüşmenin genel belliği ve tamamlama: son sorudan sonra
              if (qs.isEmpty || current == qs.length - 1) ...[
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey('visit-notes'),
                  controller: _notes,
                  minLines: 2,
                  maxLines: 6,
                  decoration: InputDecoration(labelText: l.visitNotes),
                  onChanged: (s) => _notesDebounce(() => _save(_qa.updateVisit(v.id, notes: s))),
                ),
                if (!locked) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const ValueKey('visit-complete'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => _complete(v),
                    icon: const Icon(LucideIcons.circleCheck),
                    label: Text(l.visitComplete),
                  ),
                ],
              ],
            ]),
          ),
        ),
      ]),
    );
  }

  /// Üstteki kısa çubuk: panel düğmesi, «3 / 34», ilerleme, ✓/✗ sayısı.
  Widget _bar(Visit v, VisitProgress p, int current) {
    final l = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final n = v.questions.length;
    return Material(
      color: Colors.white,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            IconButton(
              key: const ValueKey('vs-menu'),
              tooltip: l.vsPanel,
              icon: const Icon(LucideIcons.panelLeftOpen, color: kBlue),
              onPressed: () => _scaffold.currentState?.openDrawer(),
            ),
            Text(n == 0 ? '0 / 0' : '${current + 1} / $n',
                key: const ValueKey('vs-pos'), style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(width: 12),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: p.total == 0 ? 0 : p.completed / p.total,
                  minHeight: 8,
                  backgroundColor: kIconBg,
                  color: kBlue,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text('${p.completed}/${p.total}', style: text.bodySmall?.copyWith(color: kGrey)),
          ]),
          if (p.requiredLeft > 0 || v.questions.any((q) => q.hasCriteria))
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Wrap(spacing: 12, children: [
                if (v.questions.any((q) => q.hasCriteria))
                  Text(l.verdictCounts(p.accepted, p.rejected),
                      key: const ValueKey('visit-verdicts'),
                      style: const TextStyle(color: Color(0xFF16A34A), fontSize: 12, fontWeight: FontWeight.w600)),
                if (p.requiredLeft > 0)
                  Text(l.visitRequiredLeft(p.requiredLeft),
                      key: const ValueKey('visit-required-left'),
                      style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12)),
              ]),
            ),
        ]),
      ),
    );
  }

  /// Sol panel: görüşmenin özeti ve Jogapsyz / Jogaply soru listeleri (tembel liste).
  Widget _panel(Visit v, VisitProgress p, int current) {
    final l = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final color = visitStatusColor(v.status);
    final qs = v.questions;
    final unanswered = [
      for (var i = 0; i < qs.length; i++)
        if (qs[i].answer.status == AnswerStatus.unanswered) i
    ];
    final answered = [
      for (var i = 0; i < qs.length; i++)
        if (qs[i].answer.status != AnswerStatus.unanswered) i
    ];
    Widget list(List<int> idx, String empty) => idx.isEmpty
        ? Padding(
            padding: const EdgeInsets.all(24),
            child: Text(empty, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
          )
        : ListView.builder(
            itemCount: idx.length,
            itemBuilder: (ctx, k) {
              final i = idx[k];
              final q = qs[i];
              final verdict = q.answer.verdict;
              return ListTile(
                key: ValueKey('vs-q-${q.id}'),
                dense: true,
                selected: i == current,
                selectedTileColor: kIconBg,
                leading: CircleAvatar(
                  radius: 14,
                  backgroundColor: i == current ? kBlue : kIconBg,
                  child: Text('${i + 1}', style: TextStyle(fontSize: 11, color: i == current ? Colors.white : kGrey)),
                ),
                title: Text(q.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: switch (verdict) {
                  Verdict.accept => const Text('✓', style: TextStyle(color: Color(0xFF16A34A), fontSize: 16)),
                  Verdict.reject => const Text('✗', style: TextStyle(color: Color(0xFFDC2626), fontSize: 16)),
                  Verdict.none => null,
                },
                onTap: () {
                  _go(i);
                  Navigator.of(ctx).pop();
                },
              );
            },
          );

    return Drawer(
      key: const ValueKey('vs-panel'),
      width: 320,
      child: SafeArea(
        child: DefaultTabController(
          length: 2,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  // yersiz görüşmede yer adı yerine görüşmenin adı
                  Icon(v.locationId.isEmpty ? LucideIcons.briefcaseBusiness : LucideIcons.mapPin,
                      size: 18, color: kGrey),
                  const SizedBox(width: 6),
                  Expanded(
                      child: Text(v.locationId.isEmpty ? (v.title.isEmpty ? l.visitUntitled : v.title) : v.locationName,
                          style: text.titleMedium)),
                  QaBadge(label: visitStatusLabel(l, v.status), color: color),
                ]),
                const SizedBox(height: 4),
                Text(formatDate(v.plannedAt), style: text.bodySmall?.copyWith(color: kGrey)),
                const SizedBox(height: 10),
                Row(children: [
                  Text('${p.completed}/${p.total}', style: text.titleSmall),
                  const SizedBox(width: 8),
                  Text('${p.percent}%', style: text.bodySmall?.copyWith(color: kGrey)),
                ]),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  QaBadge(label: l.sumAnswered(p.answered), color: const Color(0xFF10B981)),
                  QaBadge(label: l.sumNa(p.notApplicable)),
                  QaBadge(label: l.sumUnanswered(p.unanswered), color: const Color(0xFFDC2626)),
                  if (qs.any((q) => q.hasCriteria))
                    QaBadge(label: l.verdictCounts(p.accepted, p.rejected), color: const Color(0xFF16A34A)),
                  if (p.followUps > 0) QaBadge(label: l.sumFollowUps(p.followUps), color: const Color(0xFFF59E0B)),
                  if (p.photos > 0) QaBadge(label: l.sumPhotos(p.photos), color: kBlue, icon: LucideIcons.image),
                  if (p.documents > 0) QaBadge(label: l.sumDocs(p.documents), color: kBlue, icon: LucideIcons.fileText),
                ]),
              ]),
            ),
            TabBar(tabs: [
              Tab(key: const ValueKey('vs-tab-unanswered'), text: l.vsUnanswered(unanswered.length)),
              Tab(key: const ValueKey('vs-tab-answered'), text: l.vsAnswered(answered.length)),
            ]),
            Expanded(
              child: TabBarView(children: [
                list(unanswered, l.vsNoneLeft),
                list(answered, l.vsNoneAnswered),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Bir sorunun cevap kartı; değer türüne göre giriş alanı.
class _AnswerCard extends StatefulWidget {
  const _AnswerCard(
      {super.key,
      required this.visitId,
      required this.q,
      required this.save,
      this.locked = false,
      this.highlight = false});

  /// Kilitli ziyarette cevap, not ve ekler yalnızca okunur; takip alanları açık kalır.
  final bool locked;

  /// Aramadan gelinen soru mavi çerçeveyle vurgulanır.
  final bool highlight;

  final String visitId;
  final VisitQuestion q;
  final Future<void> Function(Future<void>) save;

  @override
  State<_AnswerCard> createState() => _AnswerCardState();
}

class _AnswerCardState extends State<_AnswerCard> {
  late final QaController _qa = context.read<AppController>().qa;
  late final QuestionAnswer _a0 = widget.q.answer;
  late final _note = TextEditingController(text: _a0.note);
  late final _followNote = TextEditingController(text: _a0.followUpNote);
  // alan başına ayrı: hızlı alan değişiminde önceki bekleyen kayıt kaybolmasın
  final _debNote = Debounce(), _debFollow = Debounce();
  bool noteOpen = false;

  String get _vid => widget.visitId;
  String get _qid => widget.q.id;
  QuestionAnswer get _a => widget.q.answer;

  @override
  void dispose() {
    for (final d in [_debNote, _debFollow]) {
      d.flush();
    }
    for (final c in [_note, _followNote]) {
      c.dispose();
    }
    super.dispose();
  }

  void _set(AnswerValue? v) => widget.save(_qa.setAnswer(_vid, _qid, v));

  Future<DateTime?> _pickDate(DateTime? initial) {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initial ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
  }

  /// Fotoğraflar küçük resim; belgeler Kitaphana'dan (silinmişse «tapylmady»). Kaldırmak yalnız bağlantıyı siler.
  Widget _attachments(AppLocalizations l) {
    final atts = _a.attachments;
    if (atts.isEmpty) return const SizedBox.shrink();
    final library = context.watch<AppController>().library;
    final photos = [
      for (final x in atts)
        if (x.kind == AttachmentKind.photo && x.photoPath != null) x
    ];
    final docs = [
      for (final x in atts)
        if (x.kind == AttachmentKind.document) x
    ];
    final videos = [
      for (final x in atts)
        if (x.kind == AttachmentKind.video && x.photoPath != null) x
    ];
    final k = 'vq-$_qid';
    Widget unlink(AnswerAttachment x) => IconButton(
          key: ValueKey('$k-unlink-${x.id}'),
          tooltip: l.removeAttachment,
          icon: const Icon(LucideIcons.unlink, color: kGrey, size: 20),
          onPressed: () => widget.save(_qa.removeAttachment(_vid, _qid, x.id)),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (photos.isNotEmpty)
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final x = photos[i];
                return GestureDetector(
                  key: ValueKey('$k-photo-${x.id}'),
                  onTap: () => showPhotoView(context, x.photoPath!,
                      widget.locked ? null : () => widget.save(_qa.removeAttachment(_vid, _qid, x.id))),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(kButtonRadius),
                    child: SizedBox(width: 72, height: 72, child: photoImage(x.photoPath!, fit: BoxFit.cover)),
                  ),
                );
              },
            ),
          ),
        if (videos.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: photos.isEmpty ? 0 : 8),
            child: MediaStrip(
              items: videos,
              onCaption: widget.locked ? null : (id, s) => widget.save(_qa.setAttachmentCaption(_vid, _qid, id, s)),
              onRemove: widget.locked ? null : (id) => widget.save(_qa.removeAttachment(_vid, _qid, id)),
            ),
          ),
        for (final x in docs)
          if (library.byId(x.documentId ?? '') case final d?)
            DocTile(doc: d, subtitle: formatSize(d.size), trailing: widget.locked ? null : unlink(x))
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                const Icon(LucideIcons.fileX, color: Color(0xFFDC2626)),
                const SizedBox(width: 12),
                Expanded(child: Text(l.docMissing, style: const TextStyle(color: kGrey))),
                if (!widget.locked) unlink(x),
              ]),
            ),
      ]),
    );
  }

  /// Yeni belge önce Kitaphana'ya eklenir; ya da Kitaphana'dan, henüz ekli olmayan bir belge seçilir.
  Future<void> _addVideo(PhotoSource source) async {
    final atts = await context.read<AppController>().pickVideoAttachments(source);
    if (atts.isNotEmpty) await widget.save(_qa.addAttachments(_vid, _qid, atts));
  }

  Future<void> _attachDoc() async {
    final l = AppLocalizations.of(context)!;
    final library = context.read<AppController>().library;
    final attached = {
      for (final x in _a.attachments)
        if (x.documentId != null) x.documentId
    };
    final choices = library.docs.where((d) => !attached.contains(d.id)).toList()
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    final pick = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.75),
          child: ListView(shrinkWrap: true, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(l.attachDoc, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            ListTile(
              key: const ValueKey('vq-doc-import'),
              leading: const Icon(LucideIcons.filePlus, color: kBlue),
              title: Text(l.attachNewDoc),
              onTap: () => Navigator.pop(ctx, ''),
            ),
            const Divider(),
            if (choices.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Text(l.filesEmpty, style: const TextStyle(color: kGrey)),
              ),
            for (final d in choices)
              ListTile(
                key: ValueKey('vq-doc-pick-${d.id}'),
                leading: DocBadge(kind: d.kind),
                title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${formatSize(d.size)} · ${formatDate(d.createdAt)}'),
                onTap: () => Navigator.pop(ctx, d.id),
              ),
          ]),
        ),
      ),
    );
    if (pick == null) return;
    final ids = pick.isEmpty ? [for (final d in await library.importDocs()) d.id] : [pick];
    if (ids.isNotEmpty) await widget.save(_qa.attachDocuments(_vid, _qid, ids));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final q = widget.q;
    final a = _a;
    final k = 'vq-$_qid';
    final text = Theme.of(context).textTheme;
    final done = a.status != AnswerStatus.unanswered;
    final showNote = noteOpen || a.note.isNotEmpty;
    final locked = widget.locked;
    return Card(
      key: widget.highlight ? ValueKey('vq-highlight-$_qid') : null,
      margin: const EdgeInsets.only(top: 12),
      shape: widget.highlight
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kCardRadius), side: const BorderSide(color: kBlue, width: 2))
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(done ? LucideIcons.circleCheck : LucideIcons.circle,
                size: 20, color: done ? const Color(0xFF10B981) : kBorder),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: q.title),
                    if (q.required) const TextSpan(text: ' *', style: TextStyle(color: Color(0xFFDC2626))),
                  ]),
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            ),
            if (q.priority != QuestionPriority.none)
              QaBadge(label: priorityLabel(l, q.priority), color: priorityColor(q.priority), icon: LucideIcons.flag),
          ]),
          if (q.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 30, top: 2),
              child: Text(q.description, style: text.bodySmall?.copyWith(color: kGrey)),
            ),
          if (q.hasCriteria)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: CriteriaTable(
                keyPrefix: k,
                reject: q.reject,
                accept: q.accept,
                verdict: a.verdict,
                onPick:
                    locked ? null : (x) => widget.save(_qa.setVerdict(_vid, _qid, a.verdict == x ? Verdict.none : x)),
              ),
            ),
          const SizedBox(height: 10),
          // kilitliyken cevap görünür ama değiştirilemez
          Builder(builder: (_) {
            final input = AnswerValueInput(
              keyPrefix: k,
              type: q.type,
              options: q.options,
              value: a.value,
              onChanged: _set,
            );
            return locked ? IgnorePointer(child: Opacity(opacity: 0.6, child: input)) : input;
          }),
          _attachments(l),
          Wrap(spacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (q.type != AnswerType.yesNo && !locked)
              FilterChip(
                key: ValueKey('$k-na'),
                label: Text(l.answerNa),
                selected: a.notApplicable,
                onSelected: (on) => widget.save(_qa.setNotApplicable(_vid, _qid, on)),
              ),
            if (!locked)
              TextButton.icon(
                key: ValueKey('$k-note-btn'),
                onPressed: () => setState(() => noteOpen = !noteOpen),
                icon: const Icon(LucideIcons.stickyNote, size: 16),
                label: Text(l.answerNote),
              ),
            TextButton.icon(
              key: ValueKey('$k-follow-btn'),
              style: a.followUp ? TextButton.styleFrom(foregroundColor: const Color(0xFFF59E0B)) : null,
              onPressed: () => widget.save(_qa.setFollowUp(_vid, _qid, on: !a.followUp)),
              icon: Icon(a.followUp ? LucideIcons.bellRing : LucideIcons.bell, size: 16),
              label: Text(l.followUp),
            ),
            if (!locked) ...[
              IconButton(
                key: ValueKey('$k-camera'),
                tooltip: l.takePhoto,
                icon: const Icon(LucideIcons.camera, size: 18, color: kBlue),
                onPressed: () => widget.save(_qa.addPhotos(_vid, _qid, PhotoSource.camera)),
              ),
              IconButton(
                key: ValueKey('$k-gallery'),
                tooltip: l.fromGallery,
                icon: const Icon(LucideIcons.images, size: 18, color: kBlue),
                onPressed: () => widget.save(_qa.addPhotos(_vid, _qid, PhotoSource.gallery)),
              ),
              IconButton(
                key: ValueKey('$k-video-camera'),
                tooltip: l.videoRecord,
                icon: const Icon(LucideIcons.video, size: 18, color: kBlue),
                onPressed: () => _addVideo(PhotoSource.camera),
              ),
              IconButton(
                key: ValueKey('$k-video-gallery'),
                tooltip: l.videoGallery,
                icon: const Icon(LucideIcons.film, size: 18, color: kBlue),
                onPressed: () => _addVideo(PhotoSource.gallery),
              ),
              IconButton(
                key: ValueKey('$k-doc'),
                tooltip: l.attachDoc,
                icon: const Icon(LucideIcons.paperclip, size: 18, color: kBlue),
                onPressed: _attachDoc,
              ),
            ],
          ]),
          if (showNote)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TextField(
                key: ValueKey('$k-note'),
                controller: _note,
                readOnly: locked,
                minLines: 1,
                maxLines: 5,
                decoration: InputDecoration(labelText: l.answerNote),
                onChanged: (s) => _debNote(() => widget.save(_qa.setNote(_vid, _qid, s))),
              ),
            ),
          if (a.followUp)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              // Material: içindeki onay kutusunun dokunma efekti görünsün
              child: Material(
                color: const Color(0xFFFEF6E7),
                borderRadius: BorderRadius.circular(kButtonRadius),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: ValueKey('$k-follow-date'),
                        onPressed: () async {
                          final d = await _pickDate(a.followUpDate);
                          if (d != null) await widget.save(_qa.setFollowUp(_vid, _qid, date: () => d));
                        },
                        icon: const Icon(LucideIcons.calendarClock, size: 16),
                        label: Text(a.followUpDate == null
                            ? l.followUpDate
                            : '${l.followUpDate}: ${formatDate(a.followUpDate!)}'),
                      ),
                    ),
                    TextField(
                      key: ValueKey('$k-follow-note'),
                      controller: _followNote,
                      minLines: 1,
                      maxLines: 3,
                      decoration: InputDecoration(labelText: l.followUpNote),
                      onChanged: (s) => _debFollow(() => widget.save(_qa.setFollowUp(_vid, _qid, note: s))),
                    ),
                    CheckboxListTile(
                      key: ValueKey('$k-follow-done'),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(l.followUpDone),
                      value: a.followUpDone,
                      onChanged: (on) => widget.save(_qa.setFollowUp(_vid, _qid, done: on ?? false)),
                    ),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Sunumdaki tablo satırı gibi: yan yana kırmızı ✗ ve yeşil ✓ hücreleri; dokunulan hücre seçilir.
class CriteriaTable extends StatelessWidget {
  const CriteriaTable(
      {super.key,
      required this.keyPrefix,
      required this.reject,
      required this.accept,
      required this.verdict,
      required this.onPick});

  final String keyPrefix;
  final String reject;
  final String accept;
  final Verdict verdict;

  /// null: kilitli (yalnız gösterilir).
  final ValueChanged<Verdict>? onPick;

  static const _red = Color(0xFFDC2626), _green = Color(0xFF16A34A);

  Widget _cell(BuildContext context, Verdict v, String head, String body, Color color) {
    final on = verdict == v;
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Material(
        color: color.withValues(alpha: on ? 0.16 : 0.04),
        child: InkWell(
          key: ValueKey('$keyPrefix-${v.name}'),
          onTap: onPick == null ? null : () => onPick!(v),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(head, style: text.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w700)),
                ),
                if (on) Icon(LucideIcons.circleCheck, size: 16, color: color),
              ]),
              const SizedBox(height: 4),
              Text(body.isEmpty ? '—' : body, style: text.bodySmall),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final border = verdict == Verdict.reject
        ? _red
        : verdict == Verdict.accept
            ? _green
            : kBorder;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(kButtonRadius),
        border: Border.all(color: border, width: verdict == Verdict.none ? 1 : 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _cell(context, Verdict.reject, l.critReject, reject, _red),
          const VerticalDivider(width: 1, thickness: 1, color: kBorder),
          _cell(context, Verdict.accept, l.critAccept, accept, _green),
        ]),
      ),
    );
  }
}
